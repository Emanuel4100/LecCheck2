// For scripts/check_linux_frame_pacing.sh: a virtual pointer moving over the
// middle of a headless sway's output every 4 ms until killed, so the test app
// gets pointer events as it would from a mouse. Each one makes Flutter ask for
// a vsync tick that draws nothing, which must not count as a frame made.
#include <stdint.h>
#include <stdio.h>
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

int main(void) {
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
  for (uint32_t i = 0;; i++) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    const uint32_t ms = now.tv_sec * 1000 + now.tv_nsec / 1000000;
    // Absolute, within a 1280×800 extent: stays over the window.
    zwlr_virtual_pointer_v1_motion_absolute(pointer, ms, 600 + (i % 2) * 40,
                                            400, 1280, 800);
    zwlr_virtual_pointer_v1_frame(pointer);
    if (wl_display_flush(display) < 0) return 0;
    const struct timespec pause = {0, 4000000};
    nanosleep(&pause, NULL);
  }
}
