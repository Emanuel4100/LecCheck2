# Copied code for the Linux runner's frame pacing (frame_pacing.cc)

- `flutter/embedder.h` (and its `LICENSE`, BSD-3-Clause): Flutter's embedder API
  header, copied unchanged from the pinned Flutter SDK,
  `$FLUTTER_ROOT/engine/src/flutter/shell/platform/embedder/embedder.h` (Flutter
  3.47.6). The runner reads the engine's function table and start arguments with
  these layouts, so the copy must match the engine: after every Flutter upgrade,
  copy it again (`scripts/check_linux_frame_pacing.sh --header` says whether it
  differs). A mismatch never crashes: frame pacing turns itself off.
- `wayland/presentation-time-*`: the `wp_presentation` protocol (stable,
  wayland-protocols 1.50), generated unchanged with
  `wayland-scanner client-header` and `wayland-scanner private-code` from
  `presentation-time.xml`. Kept here so building needs neither wayland-scanner
  nor wayland-protocols.
