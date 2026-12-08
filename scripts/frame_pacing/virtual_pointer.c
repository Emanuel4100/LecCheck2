// A virtual pointer in a headless sway (1280×800 output), until killed:
//
//   virtual_pointer                  moves over the middle every 4 ms, for
//                                    scripts/check_linux_frame_pacing.sh: each
//                                    event makes Flutter ask for a vsync tick
//                                    that draws nothing, which must not count
//                                    as a frame made.
//   virtual_pointer wheel X Y MS N   at (X, Y), a wheel notch every MS ms, N
//                                    down then N up, as when scrolling with a
//                                    mouse (scripts/frame_pacing/
//                                    scroll_test_copy.sh).
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <wayland-client.h>

#include "virtual-pointer-client.h"

static struct zwlr_virtual_pointer_manager_v1* manager;
static struct wl_seat* seat;

static void on_global(void* data, struct wl_registry* registry, uint32_t name,
                      const char* interface, uint32_t version) {
  if (strcmp(interface, zwlr_virtual_pointer_manager_v1_interface.name) == 0) {
    manager = wl_registry_bind(registry, name,
                               &zwlr_virtual_pointer_manager_v1_interface, 1);
  } else if (strcmp(interface, wl_seat_interface.name) == 0 && seat == NULL) {
    seat = wl_registry_bind(registry, name, &wl_seat_interface, 1);
  }
}

static void on_global_remove(void* data, struct wl_registry* registry,
                             uint32_t name) {}

static const struct wl_registry_listener listener = {on_global,
                                                     on_global_remove};

static uint32_t now_ms(void) {
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return now.tv_sec * 1000 + now.tv_nsec / 1000000;
}

static void sleep_ms(long ms) {
  const struct timespec pause = {ms / 1000, (ms % 1000) * 1000000};
  nanosleep(&pause, NULL);
}

// Notches of the vertical wheel at (x, y), every ms, n down then n up.
static int wheel(struct wl_display* display,
                 struct zwlr_virtual_pointer_v1* pointer, int x, int y, int ms,
                 int n) {
  zwlr_virtual_pointer_v1_motion_absolute(pointer, now_ms(), x, y, 1280, 800);
  zwlr_virtual_pointer_v1_frame(pointer);
  for (uint32_t i = 0;; i++) {
    const int direction = (i / n) % 2 ? -1 : 1;
    zwlr_virtual_pointer_v1_axis_source(pointer, WL_POINTER_AXIS_SOURCE_WHEEL);
    zwlr_virtual_pointer_v1_axis_discrete(
        pointer, now_ms(), WL_POINTER_AXIS_VERTICAL_SCROLL,
        wl_fixed_from_int(15 * direction), direction);
    zwlr_virtual_pointer_v1_frame(pointer);
    if (wl_display_flush(display) < 0) return 0;
    sleep_ms(ms);
  }
}

int main(int argc, char** argv) {
  const int scroll = argc == 6 && strcmp(argv[1], "wheel") == 0;
  if (argc != 1 && !scroll) {
    fprintf(stderr, "usage: virtual_pointer [wheel X Y MS N]\n");
    return 2;
  }
  struct wl_display* display = wl_display_connect(NULL);
  if (display == NULL) {
    fprintf(stderr, "virtual_pointer: no Wayland display\n");
    return 1;
  }
  wl_registry_add_listener(wl_display_get_registry(display), &listener, NULL);
  wl_display_roundtrip(display);
  if (manager == NULL) {
    fprintf(stderr, "virtual_pointer: the compositor has no virtual pointers\n");
    return 1;
  }
  struct zwlr_virtual_pointer_v1* pointer =
      zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, seat);
  if (scroll) {
    const int n = atoi(argv[5]);
    return wheel(display, pointer, atoi(argv[2]), atoi(argv[3]), atoi(argv[4]),
                 n > 0 ? n : 1);
  }
  for (uint32_t i = 0;; i++) {
    // Absolute, within a 1280×800 extent: stays over the window.
    zwlr_virtual_pointer_v1_motion_absolute(pointer, now_ms(),
                                            600 + (i % 2) * 40, 400, 1280, 800);
    zwlr_virtual_pointer_v1_frame(pointer);
    if (wl_display_flush(display) < 0) return 0;
    sleep_ms(4);
  }
}
