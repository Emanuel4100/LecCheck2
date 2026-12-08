#ifndef RUNNER_FRAME_PACING_H_
#define RUNNER_FRAME_PACING_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// LecCheck draws at the display's refresh rate instead of Flutter's fixed
// 60 Hz; frame_pacing.cc says why and how. LECCHECK_FRAME_PACING=flutter keeps
// Flutter's 60 Hz.

// Before the view is realized, which starts the engine: gives the engine a
// vsync callback.
void frame_pacing_prepare(FlView* view);

// Once the window and the view are realized: GTK's side, the measurement of
// what reached the screen and the com.leccheck.app/rendering channel.
void frame_pacing_start(GtkWindow* window, FlView* view);

#endif  // RUNNER_FRAME_PACING_H_
