#include "frame_pacing.h"

// Why this exists
//
// Flutter's Linux engine draws at 60 frames a second whatever the display
// (flutter/flutter#183703), for two reasons:
//
// 1. The Linux embedder gives the engine no vsync callback, so the engine
//    falls back to a timer fixed at 1/60 s (VsyncWaiterFallback). Windows'
//    embedder passes one that ticks at the display's rate.
// 2. Flutter shows a frame with gdk_cairo_draw_from_gl, and on Wayland GTK 3's
//    GL path never asks the compositor when frames are shown. GTK's frame
//    clock then never learns the display's rate and paints at most every
//    16667 µs (FRAME_INTERVAL in gdkframeclockidle.c).
//
// On a 100 Hz display, 60 frames a second show for 20, 20 and 10 ms: judder.
// Fixing one without the other doesn't help: frames made faster than GTK
// paints are thrown away.
//
// On Wayland the runner fixes both:
//
// 1. Before the engine starts, it finds the engine's function table in
//    FlEngine (fl_engine_get_embedder_api() isn't exported) and wraps its
//    Initialize to add a vsync callback. The callback snaps to the display's
//    refresh grid, like FlutterWindowsEngine::OnVsync, and takes the grid's
//    phase from when the compositor showed the last frame (wp_presentation),
//    so a frame starts right after a refresh.
// 2. Each GTK frame, it sets the frame's refresh_interval to half the
//    display's: GTK then paints as soon as Flutter's frame is ready, and
//    Flutter's vsync alone sets the pace. (At the full interval GTK would
//    hold frames to a grid of its own, out of step with the display.)
//
// Both reach into private layouts (FlEngine, GdkFrameTimings), so each is
// checked before use: when something doesn't match, LecCheck draws at 60 as
// before.
//
// Experimental, so off unless turned on: Settings → Appearance writes
// $XDG_CONFIG_HOME/com.leccheck.app/rendering.ini through the channel below,
// read here before the engine starts (a change applies at the next start).
// LECCHECK_FRAME_PACING=display turns it on whatever the setting (for
// scripts/check_linux_frame_pacing.sh); LECCHECK_FRAME_PACING=flutter turns it
// off whatever the setting, in case LecCheck can't be used with it on.
//
// wp_presentation also measures what reached the screen (frames per second
// while something moves) for Settings → Developer → Rendering. Flutter's own
// frame timings count frames made, which on Linux may never have been shown;
// the runner counts the frames it starts the same way as the frames shown,
// so the two differ only by frames lost.

#include <dlfcn.h>
#include <time.h>

#include <atomic>
#include <cstdint>
#include <cstring>

#include "third_party/flutter/embedder.h"

#ifdef GDK_WINDOWING_WAYLAND
#include <gdk/gdkwayland.h>

#include "third_party/wayland/presentation-time-client-protocol.h"
#endif

namespace {

constexpr int64_t kNanosecondsPerSecond = 1000000000;
// Flutter's own rate, kept until GTK's side is confirmed.
constexpr int64_t kFlutterIntervalNs = kNanosecondsPerSecond / 60;
// Displays from 24 to 500 Hz; anything else is a wrong answer.
constexpr int64_t kShortestIntervalNs = kNanosecondsPerSecond / 500;
constexpr int64_t kLongestIntervalNs = kNanosecondsPerSecond / 24;

// The pointers after FlutterEngineProcTable's struct_size. A new Flutter with
// more functions stops the build here: copy its embedder.h (see
// third_party/README.md) and check this file still holds.
constexpr size_t kEngineFunctions =
    (sizeof(FlutterEngineProcTable) - sizeof(size_t)) / sizeof(void*);
static_assert(kEngineFunctions == 40,
              "embedder.h is not the one frame_pacing.cc was written for");

// --------------------------------------------------------------- state --

// For Settings → Developer → Rendering. Main thread.
gboolean display_pacing = FALSE;
const char* off_reason = "not started";

// Settings → Appearance's choice as saved now, and as it was when LecCheck
// started (what this run uses); whether the display is a Wayland one.
gboolean saved_enabled = FALSE;
gboolean started_enabled = FALSE;
gboolean wayland_display = FALSE;

// The engine's own functions, from its table.
FlutterEngineInitializeFnPtr engine_initialize = nullptr;
FlutterEngineOnVsyncFnPtr engine_on_vsync = nullptr;
FlutterEngineGetCurrentTimeFnPtr engine_current_time = nullptr;
std::atomic<FLUTTER_API_SYMBOL(FlutterEngine)> engine_handle{nullptr};
gboolean vsync_installed = FALSE;

// Written on GTK's main thread, read by the vsync callback on Flutter's UI
// thread (the same thread unless LECCHECK_UI_THREAD=separate).
std::atomic<int64_t> frame_interval_ns{kFlutterIntervalNs};
std::atomic<int64_t> frame_phase_ns{0};

// --------------------------------------------------------------- vsync --

// The first tick of the grid phase + n × interval at or after now.
int64_t next_tick(int64_t now, int64_t phase, int64_t interval) {
  int64_t offset = (phase - now) % interval;
  if (offset < 0) offset += interval;
  return now + offset;
}

// The last frame's target time. Flutter gives Dart the target as the frame's
// time, which must not go back: when the interval gets shorter (pacing
// starting, a faster monitor), start + interval could come before the last
// target.
std::atomic<int64_t> last_target_ns{0};

// The last tick handed to the engine. Flutter's UI thread.
std::atomic<int64_t> last_start_ns{0};

void send_vsync(FLUTTER_API_SYMBOL(FlutterEngine) engine, intptr_t baton) {
  const int64_t interval = frame_interval_ns.load(std::memory_order_relaxed);
  const int64_t phase = frame_phase_ns.load(std::memory_order_relaxed);
  const int64_t now = static_cast<int64_t>(engine_current_time());
  // The engine begins the frame at start, not before.
  int64_t start = next_tick(now, phase, interval);
  // Never two ticks within one refresh: when the phase jumps later (another
  // monitor, a new mode, a variable refresh rate), the next tick could fall
  // just after the last one, and the frame made twice would be thrown away.
  const int64_t last_start = last_start_ns.load(std::memory_order_relaxed);
  if (last_start != 0 && start - last_start < interval / 2) start += interval;
  last_start_ns.store(start, std::memory_order_relaxed);
  int64_t target = start + interval;
  const int64_t last_target = last_target_ns.load(std::memory_order_relaxed);
  if (target < last_target) target = last_target;
  last_target_ns.store(target, std::memory_order_relaxed);
  engine_on_vsync(engine, baton, static_cast<uint64_t>(start),
                  static_cast<uint64_t>(target));
}

struct LateVsync {
  intptr_t baton;
  int tries;
};

// Only if the engine asked for a frame before Initialize returned its
// handle: the baton must still go back, or the engine waits for ever.
gboolean send_late_vsync(gpointer data) {
  auto* late = static_cast<LateVsync*>(data);
  FLUTTER_API_SYMBOL(FlutterEngine) engine = engine_handle.load();
  if (engine == nullptr && ++late->tries < 5000) return G_SOURCE_CONTINUE;
  if (engine != nullptr) send_vsync(engine, late->baton);
  g_free(late);
  return G_SOURCE_REMOVE;
}

// FlutterProjectArgs::vsync_callback.
void on_vsync(void*, intptr_t baton) {
  FLUTTER_API_SYMBOL(FlutterEngine) engine = engine_handle.load();
  if (engine != nullptr) {
    send_vsync(engine, baton);
    return;
  }
  auto* late = g_new0(LateVsync, 1);
  late->baton = baton;
  g_timeout_add(1, send_late_vsync, late);
}

// Stands in for the engine's Initialize: the same start, with a vsync
// callback.
FlutterEngineResult initialize_with_vsync(
    size_t version,
    const FlutterRendererConfig* config,
    const FlutterProjectArgs* args,
    void* user_data,
    FLUTTER_API_SYMBOL(FlutterEngine) * engine_out) {
  if (version != FLUTTER_ENGINE_VERSION || args == nullptr ||
      args->struct_size != sizeof(FlutterProjectArgs) ||
      args->vsync_callback != nullptr || engine_out == nullptr) {
    off_reason = "Flutter's engine started differently than expected";
    g_warning("Frame pacing: %s", off_reason);
    return engine_initialize(version, config, args, user_data, engine_out);
  }
  FlutterProjectArgs paced = *args;
  paced.vsync_callback = on_vsync;
  const FlutterEngineResult result =
      engine_initialize(version, config, &paced, user_data, engine_out);
  if (result == kSuccess) {
    engine_handle.store(*engine_out);
    vsync_installed = TRUE;
  }
  return result;
}

// The FlutterEngineProcTable inside the engine, or null unless exactly one
// place in it looks like one: the table's size, then only pointers into the
// library FlEngine's code is in.
FlutterEngineProcTable* find_engine_table(FlEngine* engine) {
  gpointer engine_class = g_type_class_peek(fl_engine_get_type());
  if (engine == nullptr || engine_class == nullptr) return nullptr;
  Dl_info library;
  if (dladdr(reinterpret_cast<void*>(G_OBJECT_CLASS(engine_class)->dispose),
             &library) == 0) {
    return nullptr;
  }
  GTypeQuery query;
  g_type_query(fl_engine_get_type(), &query);

  auto* bytes = reinterpret_cast<uint8_t*>(engine);
  FlutterEngineProcTable* found = nullptr;
  for (size_t offset = 0;
       offset + sizeof(FlutterEngineProcTable) <= query.instance_size;
       offset += alignof(FlutterEngineProcTable)) {
    size_t struct_size;
    std::memcpy(&struct_size, bytes + offset, sizeof(struct_size));
    if (struct_size != sizeof(FlutterEngineProcTable)) continue;
    gboolean all_in_library = TRUE;
    for (size_t i = 0; i < kEngineFunctions && all_in_library; i++) {
      void* function;
      std::memcpy(&function, bytes + offset + sizeof(size_t) + i * sizeof(void*),
                  sizeof(function));
      Dl_info info;
      all_in_library = function != nullptr && dladdr(function, &info) != 0 &&
                       info.dli_fbase == library.dli_fbase;
    }
    if (!all_in_library) continue;
    if (found != nullptr) return nullptr;
    found = reinterpret_cast<FlutterEngineProcTable*>(bytes + offset);
  }
  return found;
}

// ------------------------------------------------------------ setting --

gchar* settings_path() {
  return g_build_filename(g_get_user_config_dir(), APPLICATION_ID,
                          "rendering.ini", nullptr);
}

gboolean load_enabled() {
  g_autofree gchar* path = settings_path();
  g_autoptr(GKeyFile) file = g_key_file_new();
  if (!g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr)) {
    return FALSE;
  }
  return g_key_file_get_boolean(file, "rendering", "frame_pacing", nullptr);
}

gboolean save_enabled(gboolean enabled, GError** error) {
  g_autofree gchar* path = settings_path();
  g_autofree gchar* dir = g_path_get_dirname(path);
  g_mkdir_with_parents(dir, 0700);
  g_autoptr(GKeyFile) file = g_key_file_new();
  g_key_file_set_boolean(file, "rendering", "frame_pacing", enabled);
  return g_key_file_save_to_file(file, path, error);
}

// ------------------------------------------------------- what's on screen --

// Frames shown while something moved, from the compositor's answers.
// Frames per second on screen = frames / time; at the display's rate the
// time is one refresh per frame.
struct ScreenStats {
  gint64 frames = 0;
  // From the frame before each one counted to that frame.
  gint64 time_ns = 0;
  // Frames the compositor dropped for a newer one. Not the same as frames
  // lost: Hyprland also counts copies replaced within one refresh (2.2.1-beta
  // on a 100 Hz monitor: 24-48 in 10 s with 99.5 of 100 frames shown).
  gint64 discarded = 0;
};
ScreenStats screen_stats;
ScreenStats logged_stats;
gint64 logged_made_frames = 0;
gint64 logged_made_time_ns = 0;

// Frames made: GTK's paints while pacing, each one a frame Flutter handed
// over, timed when painted and counted like the frames shown (count_shown
// below), so a pause where nothing moved leaves the same gap in both and they
// differ only by frames that never reached the screen. Not the ticks: Flutter
// also asks for ticks that draw nothing, one after each pointer event
// (engine.cc DoDispatchPacket → Animator::ScheduleMaybeClearTraceFlowIds);
// counting those showed frames "lost" while the mouse moved (15% headless,
// with none discarded). Main thread.
gint64 made_frames = 0;
gint64 made_time_ns = 0;
int64_t last_paint_ns = 0;

void count_made(int64_t interval) {
  const int64_t now = g_get_monotonic_time() * 1000;
  const int64_t gap = now - last_paint_ns;
  if (last_paint_ns != 0 && interval > 0 && gap > 0 &&
      gap <= interval * 9 / 2) {
    made_frames++;
    made_time_ns += gap;
  }
  last_paint_ns = now;
}

double per_second(gint64 frames, gint64 time_ns) {
  return time_ns > 0
             ? frames * static_cast<double>(kNanosecondsPerSecond) / time_ns
             : 0;
}

// The display's refresh interval as GDK's monitor says, and as the
// compositor said with a shown frame (more exact, and per output).
int64_t monitor_interval_ns = 0;
int64_t reported_interval_ns = 0;
gint64 reported_at_us = 0;

int64_t sane_interval(int64_t interval) {
  return interval >= kShortestIntervalNs && interval <= kLongestIntervalNs
             ? interval
             : 0;
}

// The display's refresh interval, 0 when unknown.
int64_t display_interval_ns() {
  const gboolean reported_lately =
      reported_interval_ns > 0 &&
      g_get_monotonic_time() - reported_at_us < G_USEC_PER_SEC;
  return reported_lately ? reported_interval_ns : monitor_interval_ns;
}

#ifdef GDK_WINDOWING_WAYLAND

struct wp_presentation* presentation = nullptr;
uint32_t presentation_clock = UINT32_MAX;
int pending_feedback = 0;
int64_t last_shown_ns = 0;

// Counts a frame shown up to 4.5 refreshes after the one before; a longer
// gap is a pause between animations, not a slow frame. (Times, not refresh
// counts: nested and headless compositors report when a frame was handed
// over, not the refresh that showed it.)
void count_shown(int64_t shown_ns) {
  if (shown_ns == last_shown_ns) return;  // A commit reported twice.
  const int64_t gap = shown_ns - last_shown_ns;
  const int64_t interval = display_interval_ns();
  if (last_shown_ns != 0 && interval > 0 && gap > 0 &&
      gap <= interval * 9 / 2) {
    screen_stats.frames++;
    screen_stats.time_ns += gap;
  }
  last_shown_ns = shown_ns;
}

void on_sync_output(void*, struct wp_presentation_feedback*, struct wl_output*) {}

void on_presented(void*,
                  struct wp_presentation_feedback* feedback,
                  uint32_t seconds_high,
                  uint32_t seconds_low,
                  uint32_t nanoseconds,
                  uint32_t refresh,
                  uint32_t,
                  uint32_t,
                  uint32_t flags) {
  wp_presentation_feedback_destroy(feedback);
  pending_feedback--;
  const int64_t seconds =
      static_cast<int64_t>((static_cast<uint64_t>(seconds_high) << 32) |
                           seconds_low);
  const int64_t shown_ns = seconds * kNanosecondsPerSecond + nanoseconds;
  if (sane_interval(refresh) > 0) {
    reported_interval_ns = refresh;
    reported_at_us = g_get_monotonic_time();
  }
  count_shown(shown_ns);
  // Frames start when one was just shown: the most time before the next.
  // Only from a display's refresh, as its hardware timed it: other times
  // (headless and nested compositors report when they composed, with no
  // flags) follow LecCheck's own frames and move the phase on every frame,
  // which made ticks bunch up (two in one refresh, 130 frames a second at
  // 100 Hz) or skip refreshes. Without one, ticks keep a steady grid.
  constexpr uint32_t kRefreshTimed = WP_PRESENTATION_FEEDBACK_KIND_VSYNC |
                                     WP_PRESENTATION_FEEDBACK_KIND_HW_CLOCK;
  if (display_pacing && presentation_clock == CLOCK_MONOTONIC &&
      (flags & kRefreshTimed) == kRefreshTimed) {
    frame_phase_ns.store(shown_ns, std::memory_order_relaxed);
  }
}

void on_discarded(void*, struct wp_presentation_feedback* feedback) {
  wp_presentation_feedback_destroy(feedback);
  pending_feedback--;
  screen_stats.discarded++;
}

const struct wp_presentation_feedback_listener feedback_listener = {
    on_sync_output, on_presented, on_discarded};

void on_clock_id(void*, struct wp_presentation*, uint32_t clock) {
  presentation_clock = clock;
}

const struct wp_presentation_listener presentation_listener = {on_clock_id};

void on_global(void*,
               struct wl_registry* registry,
               uint32_t name,
               const char* interface,
               uint32_t) {
  if (presentation == nullptr &&
      std::strcmp(interface, wp_presentation_interface.name) == 0) {
    presentation = static_cast<struct wp_presentation*>(
        wl_registry_bind(registry, name, &wp_presentation_interface, 1));
    wp_presentation_add_listener(presentation, &presentation_listener,
                                 nullptr);
  }
}

void on_global_remove(void*, struct wl_registry*, uint32_t) {}

const struct wl_registry_listener registry_listener = {on_global,
                                                       on_global_remove};

// Binds wp_presentation on a queue of its own, so waiting for the compositor
// doesn't run GTK's handlers here. Its feedback then goes to GTK's queue.
void bind_presentation(GdkDisplay* display) {
  struct wl_display* wl_display = gdk_wayland_display_get_wl_display(display);
  struct wl_event_queue* queue = wl_display_create_queue(wl_display);
  auto* wrapper =
      static_cast<struct wl_display*>(wl_proxy_create_wrapper(wl_display));
  wl_proxy_set_queue(reinterpret_cast<struct wl_proxy*>(wrapper), queue);
  struct wl_registry* registry = wl_display_get_registry(wrapper);
  wl_registry_add_listener(registry, &registry_listener, nullptr);
  wl_display_roundtrip_queue(wl_display, queue);
  // The clock_id event follows the bind.
  if (presentation != nullptr) wl_display_roundtrip_queue(wl_display, queue);
  wl_registry_destroy(registry);
  wl_proxy_wrapper_destroy(wrapper);
  if (presentation != nullptr) {
    wl_proxy_set_queue(reinterpret_cast<struct wl_proxy*>(presentation),
                       nullptr);
  }
  wl_event_queue_destroy(queue);
}

// Asks when this paint's frame is shown. A few at most wait for an answer.
void request_feedback(GdkWindow* window) {
  if (presentation == nullptr || pending_feedback >= 8) return;
  struct wl_surface* surface = gdk_wayland_window_get_wl_surface(window);
  if (surface == nullptr) return;
  struct wp_presentation_feedback* feedback =
      wp_presentation_feedback(presentation, surface);
  wp_presentation_feedback_add_listener(feedback, &feedback_listener, nullptr);
  pending_feedback++;
}

#endif  // GDK_WINDOWING_WAYLAND

// ---------------------------------------------------------------- GTK --

// gtk-3-24's struct _GdkFrameTimings (gdk/gdkframeclockprivate.h) up to the
// field this file sets; checked against GTK's own getters before use.
struct FrameTimingsStart {
  guint ref_count;
  gint64 frame_counter;
  guint64 cookie;
  gint64 frame_time;
  gint64 smoothed_frame_time;
  gint64 drawn_time;
  gint64 presentation_time;
  gint64 refresh_interval;
};

enum class Layout { kUnknown, kMatches, kDiffers };
Layout timings_layout = Layout::kUnknown;

gboolean timings_layout_matches(GdkFrameTimings* timings) {
  auto* start = reinterpret_cast<FrameTimingsStart*>(timings);
  if (start->frame_counter != gdk_frame_timings_get_frame_counter(timings)) {
    return FALSE;
  }
  // Values that happen to match prove little (they're often 0): GTK must
  // read back one written here. An older GTK reads it elsewhere; the field
  // written is inside its struct either way, and is restored.
  const gint64 saved = start->refresh_interval;
  start->refresh_interval = 0x5eed5eed;
  const gboolean matches =
      gdk_frame_timings_get_refresh_interval(timings) == 0x5eed5eed;
  start->refresh_interval = saved;
  return matches;
}

int64_t monitor_refresh_interval_ns(GdkWindow* window) {
  GdkMonitor* monitor = gdk_display_get_monitor_at_window(
      gdk_window_get_display(window), window);
  if (monitor == nullptr) return 0;
  const int millihertz = gdk_monitor_get_refresh_rate(monitor);
  if (millihertz <= 0) return 0;
  return sane_interval(kNanosecondsPerSecond * 1000 / millihertz);
}

// GdkFrameClock::before-paint, each GTK frame, before it draws.
void on_before_paint(GdkFrameClock* clock, gpointer user_data) {
  GdkWindow* window = gtk_widget_get_window(GTK_WIDGET(user_data));
  if (window == nullptr) return;
  // The window may have moved to another monitor, or the mode changed.
  monitor_interval_ns = monitor_refresh_interval_ns(window);
  const int64_t display_interval = display_interval_ns();
  if (vsync_installed) count_made(display_interval);

  if (vsync_installed && timings_layout != Layout::kDiffers) {
    GdkFrameTimings* timings = gdk_frame_clock_get_current_timings(clock);
    if (timings != nullptr && timings_layout == Layout::kUnknown) {
      if (timings_layout_matches(timings)) {
        timings_layout = Layout::kMatches;
      } else {
        timings_layout = Layout::kDiffers;
        off_reason = "GTK's frame clock isn't the one this build knows";
        g_warning("Frame pacing: %s", off_reason);
      }
    }
    if (timings != nullptr && timings_layout == Layout::kMatches) {
      if (display_interval > 0) {
        reinterpret_cast<FrameTimingsStart*>(timings)->refresh_interval =
            display_interval / 2 / 1000;
        frame_interval_ns.store(display_interval, std::memory_order_relaxed);
        display_pacing = TRUE;
      } else if (!display_pacing) {
        off_reason = "the display's refresh rate is unknown";
      }
    }
  }

#ifdef GDK_WINDOWING_WAYLAND
  request_feedback(window);
#endif
}

// ------------------------------------------------------------ reporting --

double refresh_hz() {
  const int64_t interval = display_interval_ns();
  return interval > 0 ? static_cast<double>(kNanosecondsPerSecond) / interval
                      : 0;
}

// LECCHECK_FRAME_PACING_LOG=1: one line every 2 seconds on stderr, for
// scripts/check_linux_frame_pacing.sh.
gboolean log_stats(gpointer) {
  const gint64 frames = screen_stats.frames - logged_stats.frames;
  const gint64 made = made_frames - logged_made_frames;
  g_printerr(
      "leccheck-frame-pacing pacing=%s refresh_hz=%.2f frames=%" G_GINT64_FORMAT
      " on_screen_fps=%.1f made_fps=%.1f discarded=%" G_GINT64_FORMAT
      " reason=\"%s\"\n",
      display_pacing ? "display" : "flutter", refresh_hz(), frames,
      per_second(frames, screen_stats.time_ns - logged_stats.time_ns),
      per_second(made, made_time_ns - logged_made_time_ns),
      screen_stats.discarded - logged_stats.discarded,
      display_pacing ? "" : off_reason);
  logged_stats = screen_stats;
  logged_made_frames = made_frames;
  logged_made_time_ns = made_time_ns;
  return G_SOURCE_CONTINUE;
}

// com.leccheck.app/rendering: status and reset, for Settings → Developer →
// Rendering and diagnostics; setEnabled(bool), for Settings → Appearance.
void on_rendering_call(FlMethodChannel*, FlMethodCall* call, gpointer) {
  const gchar* method = fl_method_call_get_name(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "status") == 0) {
    g_autoptr(FlValue) status = fl_value_new_map();
    fl_value_set_string_take(
        status, "pacing",
        fl_value_new_string(display_pacing ? "display" : "flutter"));
    if (!display_pacing) {
      fl_value_set_string_take(status, "reason",
                               fl_value_new_string(off_reason));
    }
    fl_value_set_string_take(status, "refreshHz",
                             fl_value_new_float(refresh_hz()));
    fl_value_set_string_take(status, "enabled",
                             fl_value_new_bool(saved_enabled));
    fl_value_set_string_take(status, "startedEnabled",
                             fl_value_new_bool(started_enabled));
    fl_value_set_string_take(status, "wayland",
                             fl_value_new_bool(wayland_display));
#ifdef GDK_WINDOWING_WAYLAND
    fl_value_set_string_take(status, "measured",
                             fl_value_new_bool(presentation != nullptr));
#else
    fl_value_set_string_take(status, "measured", fl_value_new_bool(FALSE));
#endif
    fl_value_set_string_take(status, "frames",
                             fl_value_new_int(screen_stats.frames));
    fl_value_set_string_take(
        status, "seconds",
        fl_value_new_float(static_cast<double>(screen_stats.time_ns) /
                           kNanosecondsPerSecond));
    fl_value_set_string_take(status, "discarded",
                             fl_value_new_int(screen_stats.discarded));
    // Only with the runner's vsync: Flutter's own 60 Hz timer isn't seen.
    if (vsync_installed) {
      fl_value_set_string_take(status, "made",
                               fl_value_new_int(made_frames));
      fl_value_set_string_take(
          status, "madeSeconds",
          fl_value_new_float(static_cast<double>(made_time_ns) /
                             kNanosecondsPerSecond));
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(status));
  } else if (g_strcmp0(method, "reset") == 0) {
    screen_stats = ScreenStats();
    logged_stats = ScreenStats();
    made_frames = 0;
    made_time_ns = 0;
    logged_made_frames = 0;
    logged_made_time_ns = 0;
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "setEnabled") == 0) {
    FlValue* args = fl_method_call_get_args(call);
    g_autoptr(GError) save_error = nullptr;
    if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_BOOL) {
      response = FL_METHOD_RESPONSE(fl_method_error_response_new(
          "bad-args", "setEnabled takes a bool", nullptr));
    } else if (!save_enabled(fl_value_get_bool(args), &save_error)) {
      response = FL_METHOD_RESPONSE(fl_method_error_response_new(
          "not-saved", save_error->message, nullptr));
    } else {
      saved_enabled = fl_value_get_bool(args);
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(call, response, &error)) {
    g_warning("Frame pacing: no answer sent: %s", error->message);
  }
}

}  // namespace

void frame_pacing_prepare(FlView* view) {
  const gchar* forced = g_getenv("LECCHECK_FRAME_PACING");
  saved_enabled = load_enabled();
  started_enabled = g_strcmp0(forced, "display") == 0 ||
                    (g_strcmp0(forced, "flutter") != 0 && saved_enabled);
#ifdef GDK_WINDOWING_WAYLAND
  wayland_display = GDK_IS_WAYLAND_DISPLAY(gdk_display_get_default());
#endif
  if (g_strcmp0(forced, "flutter") == 0) {
    off_reason = "turned off (LECCHECK_FRAME_PACING=flutter)";
    return;
  }
  if (!started_enabled) {
    off_reason = "not turned on (Settings → Appearance)";
    return;
  }
#ifdef GDK_WINDOWING_WAYLAND
  if (!wayland_display) {
    off_reason = "not on Wayland";
    return;
  }
#else
  off_reason = "built without Wayland";
  return;
#endif
  // Software drawing goes through cairo, which GTK already paces; the
  // engine would still make 60 frames, as before.
  if (g_strcmp0(g_getenv("FLUTTER_LINUX_RENDERER"), "software") == 0) {
    off_reason = "software rendering";
    return;
  }
  FlutterEngineProcTable* table = find_engine_table(fl_view_get_engine(view));
  if (table == nullptr) {
    off_reason = "Flutter's engine isn't the one this build knows";
    g_warning("Frame pacing: %s", off_reason);
    return;
  }
  engine_initialize = table->Initialize;
  engine_on_vsync = table->OnVsync;
  engine_current_time = table->GetCurrentTime;
  table->Initialize = initialize_with_vsync;
  off_reason = "waiting for the first frame";
}

void frame_pacing_start(GtkWindow* window, FlView* view) {
  static FlMethodChannel* channel = nullptr;
  if (channel == nullptr) {
    g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
    channel = fl_method_channel_new(
        fl_engine_get_binary_messenger(fl_view_get_engine(view)),
        "com.leccheck.app/rendering", FL_METHOD_CODEC(codec));
    fl_method_channel_set_method_call_handler(channel, on_rendering_call,
                                              nullptr, nullptr);
  }
  if (g_strcmp0(g_getenv("LECCHECK_FRAME_PACING_LOG"), "1") == 0) {
    g_timeout_add_seconds(2, log_stats, nullptr);
  }
  // Not turned on: nothing else, so LecCheck runs as before 2.2.1-beta.
  if (!started_enabled) return;

#ifdef GDK_WINDOWING_WAYLAND
  GdkDisplay* display = gtk_widget_get_display(GTK_WIDGET(window));
  if (GDK_IS_WAYLAND_DISPLAY(display)) bind_presentation(display);
#endif
  GdkFrameClock* clock = gtk_widget_get_frame_clock(GTK_WIDGET(window));
  if (clock == nullptr) {
    if (vsync_installed) off_reason = "the window has no frame clock";
    return;
  }
  // Also when the engine's check failed: it still measures what reaches the
  // screen.
  g_signal_connect(clock, "before-paint", G_CALLBACK(on_before_paint),
                   window);
}
