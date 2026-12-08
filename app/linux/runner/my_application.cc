#include "my_application.h"

#include <dlfcn.h>
#include <flutter_linux/flutter_linux.h>

#include <cstdint>

#include "flutter/generated_plugin_registrant.h"
#include "frame_pacing.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Desktops whose apps draw their own title bar (GTK header bars). Elsewhere
// (Hyprland, Sway, KDE, …) the window manager decides, so no header bar.
static gboolean uses_header_bars() {
  const gchar* desktop = g_getenv("XDG_CURRENT_DESKTOP");
  if (desktop == nullptr) return FALSE;
  g_auto(GStrv) names = g_strsplit(desktop, ":", -1);
  for (gchar** name = names; *name != nullptr; name++) {
    if (g_ascii_strcasecmp(*name, "GNOME") == 0 ||
        g_ascii_strcasecmp(*name, "Unity") == 0 ||
        g_ascii_strcasecmp(*name, "Pantheon") == 0 ||
        g_ascii_strcasecmp(*name, "Budgie") == 0) {
      return TRUE;
    }
  }
  return FALSE;
}

// The window's size and whether it was maximized, kept between launches in
// $XDG_CONFIG_HOME/com.leccheck.app/window.ini. Not its position: Wayland
// compositors place windows themselves.
struct WindowState {
  gint width = 1280;
  gint height = 820;
  gboolean maximized = FALSE;
};
static WindowState window_state;

static gchar* window_state_path() {
  return g_build_filename(g_get_user_config_dir(), APPLICATION_ID,
                          "window.ini", nullptr);
}

static void load_window_state() {
  g_autofree gchar* path = window_state_path();
  g_autoptr(GKeyFile) file = g_key_file_new();
  if (!g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr)) return;
  g_autoptr(GError) error = nullptr;
  const gint width = g_key_file_get_integer(file, "window", "width", &error);
  if (error != nullptr) return;
  const gint height = g_key_file_get_integer(file, "window", "height", &error);
  if (error != nullptr) return;
  // A broken file shouldn't open a window too small to use.
  if (width >= 360 && height >= 600) {
    window_state.width = width;
    window_state.height = height;
  }
  window_state.maximized =
      g_key_file_get_boolean(file, "window", "maximized", nullptr);
}

static void save_window_state() {
  g_autofree gchar* path = window_state_path();
  g_autofree gchar* dir = g_path_get_dirname(path);
  g_mkdir_with_parents(dir, 0700);
  g_autoptr(GKeyFile) file = g_key_file_new();
  g_key_file_set_integer(file, "window", "width", window_state.width);
  g_key_file_set_integer(file, "window", "height", window_state.height);
  g_key_file_set_boolean(file, "window", "maximized", window_state.maximized);
  g_autoptr(GError) error = nullptr;
  if (!g_key_file_save_to_file(file, path, &error)) {
    g_warning("Window size not saved: %s", error->message);
  }
}

static guint save_source = 0;

static gboolean on_save_due(gpointer) {
  save_source = 0;
  save_window_state();
  return G_SOURCE_REMOVE;
}

// Saves half a second after the last change. Saving on "destroy" never ran:
// Flutter's engine quits the application when the window is closed without
// destroying it, and resizing sends many events.
static void save_soon() {
  if (save_source != 0) g_source_remove(save_source);
  save_source = g_timeout_add(500, on_save_due, nullptr);
}

// Remembers the size while the window isn't maximized, so un-maximizing
// next time goes back to it.
static gboolean on_configure(GtkWidget* widget, GdkEvent*, gpointer) {
  if (!window_state.maximized) {
    gint width, height;
    gtk_window_get_size(GTK_WINDOW(widget), &width, &height);
    if (width != window_state.width || height != window_state.height) {
      window_state.width = width;
      window_state.height = height;
      save_soon();
    }
  }
  return FALSE;
}

static gboolean on_window_state(GtkWidget*, GdkEventWindowState* event,
                                gpointer) {
  const gboolean maximized =
      (event->new_window_state & GDK_WINDOW_STATE_MAXIMIZED) != 0;
  if (maximized != window_state.maximized) {
    window_state.maximized = maximized;
    save_soon();
  }
  return FALSE;
}

// GTK 3 on Wayland asks EGL for a config without EGL_RENDERABLE_TYPE, which
// then means OpenGL ES 1, EGL's default. Mesa 26.2.8 (Flathub's GL.default
// 26.08 of 2026-11-30) has no OpenGL ES 1 configs, so GTK found none ("No
// available configurations for the given pixel format"), Flutter never drew a
// first frame and LecCheck ran without a window. GTK calls EGL through
// libepoxy's exported function pointers: the runner puts itself in front of
// eglChooseConfig, and when a request without a renderable type finds
// nothing, asks again for the API GTK has bound (OpenGL or OpenGL ES 2+), the
// configs GTK goes on to use anyway.
//
// EGL's types and values, as in <EGL/egl.h> (not included: CI's build image
// needn't have it, and libepoxy and libEGL are looked up at run time).
using EGLint = int32_t;
using EGLBoolean = unsigned int;
using EGLenum = unsigned int;
using ChooseConfigFunction = EGLBoolean (*)(void* display,
                                            const EGLint* attributes,
                                            void** configs, EGLint size,
                                            EGLint* count);
using QueryApiFunction = EGLenum (*)();
constexpr EGLint kEglNone = 0x3038;
constexpr EGLint kEglRenderableType = 0x3040;
constexpr EGLint kEglOpenGlEs2Bit = 0x0004;
constexpr EGLint kEglOpenGlBit = 0x0008;
constexpr EGLenum kEglOpenGlApi = 0x30A2;

static ChooseConfigFunction egl_choose_config = nullptr;
static QueryApiFunction egl_query_api = nullptr;

static EGLBoolean choose_config_with_api(void* display,
                                         const EGLint* attributes,
                                         void** configs, EGLint size,
                                         EGLint* count) {
  const EGLBoolean result =
      egl_choose_config(display, attributes, configs, size, count);
  if (!result || count == nullptr || *count > 0 || attributes == nullptr) {
    return result;
  }
  g_autoptr(GArray) retry = g_array_new(FALSE, FALSE, sizeof(EGLint));
  for (const EGLint* attribute = attributes; *attribute != kEglNone;
       attribute += 2) {
    if (attribute[0] == kEglRenderableType) return result;
    g_array_append_vals(retry, attribute, 2);
  }
  const EGLint renderable[] = {
      kEglRenderableType,
      egl_query_api() == kEglOpenGlApi ? kEglOpenGlBit : kEglOpenGlEs2Bit,
      kEglNone};
  g_array_append_vals(retry, renderable, 3);
  return egl_choose_config(display, reinterpret_cast<EGLint*>(retry->data),
                           configs, size, count);
}

static void fix_gtk_egl_config_requests() {
  // Epoxy's pointer starts at a stub that replaces it with the real function
  // on first use, so the real one comes from libEGL itself, as epoxy does.
  auto* epoxy_choose_config = reinterpret_cast<ChooseConfigFunction*>(
      dlsym(RTLD_DEFAULT, "epoxy_eglChooseConfig"));
  void* egl = dlopen("libEGL.so.1", RTLD_LAZY);
  if (epoxy_choose_config == nullptr || egl == nullptr) return;
  egl_choose_config =
      reinterpret_cast<ChooseConfigFunction>(dlsym(egl, "eglChooseConfig"));
  egl_query_api = reinterpret_cast<QueryApiFunction>(dlsym(egl, "eglQueryAPI"));
  if (egl_choose_config == nullptr || egl_query_api == nullptr) return;
  *epoxy_choose_config = choose_config_with_api;
}

// Whether GTK can make an OpenGL context for the window, the way Flutter's
// renderer does: without one (no GPU driver, a Mesa broken in a way
// fix_gtk_egl_config_requests() can't mend), Flutter would never draw a first
// frame and LecCheck would run without a window.
static gboolean opengl_works(GtkWidget* window, GError** error) {
  gtk_widget_realize(window);
  g_autoptr(GdkGLContext) context =
      gdk_window_create_gl_context(gtk_widget_get_window(window), error);
  return context != nullptr && gdk_gl_context_realize(context, error);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  // Single instance: launching LecCheck again shows the running window
  // instead of opening a second copy on the same database.
  GList* windows = gtk_application_get_windows(GTK_APPLICATION(application));
  if (windows != nullptr) {
    gtk_window_present(GTK_WINDOW(windows->data));
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  if (uses_header_bars()) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "LecCheck");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "LecCheck");
  }

  load_window_state();
  gtk_window_set_default_size(window, window_state.width, window_state.height);
  if (window_state.maximized) gtk_window_maximize(window);
  g_signal_connect(window, "configure-event", G_CALLBACK(on_configure),
                   nullptr);
  g_signal_connect(window, "window-state-event", G_CALLBACK(on_window_state),
                   nullptr);
  // Narrower than this and even the phone layout gets cramped.
  GdkGeometry limits = {};
  limits.min_width = 360;
  limits.min_height = 600;
  gtk_window_set_geometry_hints(window, nullptr, &limits, GDK_HINT_MIN_SIZE);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);
  // Dart runs on GTK's main thread by default, so a slow frame also delays
  // GTK's drawing. LECCHECK_UI_THREAD=separate tries its own thread: compare
  // Settings → Developer → Rendering with and without it.
  if (g_strcmp0(g_getenv("LECCHECK_UI_THREAD"), "separate") == 0) {
    fl_dart_project_set_ui_thread_policy(
        project, FL_UI_THREAD_POLICY_RUN_ON_SEPARATE_THREAD);
  }

  // Only where GTK still has no OpenGL (see opengl_works()), Flutter draws on
  // the CPU instead: much slower, but a window. The engine reads the choice when
  // fl_view_new() creates it. FLUTTER_LINUX_RENDERER set from outside
  // ("software" or "opengl") decides by itself.
  if (g_getenv("FLUTTER_LINUX_RENDERER") == nullptr) {
    g_autoptr(GError) error = nullptr;
    if (!opengl_works(GTK_WIDGET(window), &error)) {
      g_warning("No OpenGL (%s): Flutter draws in software",
                error != nullptr ? error->message : "unknown error");
      g_setenv("FLUTTER_LINUX_RENDERER", "software", TRUE);
    }
  }
  // Software rendering needs Skia: with Impeller on, the engine aborts at the
  // first text ("Impeller DlText cannot be drawn to a Skia canvas").
  if (g_strcmp0(g_getenv("FLUTTER_LINUX_RENDERER"), "software") == 0) {
    fl_dart_project_set_enable_impeller(project, FALSE);
  }

  FlView* view = fl_view_new(project);
  // At the display's refresh rate, not Flutter's 60 Hz: the engine starts
  // when the view is realized, so this comes first.
  frame_pacing_prepare(view);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));
  frame_pacing_start(window, view);

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Restart after a Flatpak update starts the new version (--after-update)
// while this one may still be quitting. LecCheck runs as a single instance,
// so registering now would hand over to the old one: this waits, up to 20
// seconds, until it has given up the app's name on the session bus.
static void wait_for_previous_instance() {
  g_autoptr(GDBusConnection) bus =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  if (bus == nullptr) return;
  for (int attempt = 0; attempt < 100; attempt++) {
    g_autoptr(GVariant) reply = g_dbus_connection_call_sync(
        bus, "org.freedesktop.DBus", "/org/freedesktop/DBus",
        "org.freedesktop.DBus", "NameHasOwner",
        g_variant_new("(s)", APPLICATION_ID), G_VARIANT_TYPE("(b)"),
        G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr);
    if (reply == nullptr) return;
    gboolean owned = FALSE;
    g_variant_get(reply, "(b)", &owned);
    if (!owned) return;
    g_usleep(200 * G_TIME_SPAN_MILLISECOND);
  }
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name, and
  // --after-update, which is for the runner.
  gboolean after_update = FALSE;
  GPtrArray* dart_arguments = g_ptr_array_new();
  for (gchar** argument = *arguments + 1; *argument != nullptr; argument++) {
    if (g_strcmp0(*argument, "--after-update") == 0) {
      after_update = TRUE;
    } else {
      g_ptr_array_add(dart_arguments, g_strdup(*argument));
    }
  }
  g_ptr_array_add(dart_arguments, nullptr);
  self->dart_entrypoint_arguments =
      reinterpret_cast<gchar**>(g_ptr_array_free(dart_arguments, FALSE));
  if (after_update) wait_for_previous_instance();

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // Before GTK makes its first OpenGL context.
  fix_gtk_egl_config_requests();

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // A change from the last half second isn't saved yet.
  if (save_source != 0) {
    g_source_remove(save_source);
    on_save_due(nullptr);
  }

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     static_cast<GApplicationFlags>(0),
                                     nullptr));
}
