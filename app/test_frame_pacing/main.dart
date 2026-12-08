// For scripts/check_linux_frame_pacing.sh: with LecCheck's Linux runner,
// moves a bar every frame for a few seconds, then prints what the runner says
// reached the screen and quits. Build it with
//   flutter build linux --profile -t test_frame_pacing/main.dart
// (the profile bundle, so the release bundle stays the app).
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:leccheck/core/dev/frame_stats.dart';
import 'package:leccheck/core/dev/linux_rendering.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FrameStats.instance.start();
  runApp(const _MovingBar());
  _measure();
}

Future<void> _measure() async {
  final seconds =
      int.tryParse(Platform.environment['LECCHECK_CHECK_SECONDS'] ?? '') ?? 6;
  // As if Settings → Appearance's switch were turned on: applies next start.
  final turnOn = Platform.environment['LECCHECK_CHECK_TURN_ON'] == '1';
  final saved = turnOn ? await LinuxRendering.setEnabled(true) : null;
  // Past the first frames, which are slower.
  await Future<void>.delayed(const Duration(seconds: 1));
  await LinuxRendering.reset();
  FrameStats.instance.reset();
  await Future<void>.delayed(Duration(seconds: seconds));
  final linux = await LinuxRendering.read();
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final made = FrameStats.instance.summary(
    refreshRate: view.display.refreshRate,
  );
  stdout.writeln(
    'leccheck-frame-pacing-result'
    ' pacing=${linux == null ? 'none' : (linux.displayPacing ? 'display' : 'flutter')}'
    ' refresh_hz=${linux?.refreshHz.toStringAsFixed(2)}'
    ' on_screen_fps=${linux?.onScreenFps?.toStringAsFixed(1)}'
    ' frames=${linux?.frames}'
    ' seconds=${linux?.seconds.toStringAsFixed(2)}'
    ' discarded=${linux?.discarded}'
    ' made_fps=${made?.fps?.toStringAsFixed(1)}'
    ' runner_made_fps=${linux?.madeFps?.toStringAsFixed(1)}'
    ' lost=${linux?.lostShare?.toStringAsFixed(3)}'
    ' enabled=${linux?.enabled} started_enabled=${linux?.startedEnabled}'
    '${saved == null ? '' : ' saved=$saved'}'
    ' reason="${linux?.reason ?? ''}"',
  );
  await stdout.flush();
  exit(0);
}

/// A bar crossing the window once a second, so every frame changes.
class _MovingBar extends StatefulWidget {
  const _MovingBar();

  @override
  State<_MovingBar> createState() => _MovingBarState();
}

class _MovingBarState extends State<_MovingBar>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  /// LECCHECK_CHECK_BURSTS=1: moves for 120 ms, then stands still for 30 ms,
  /// like scrolling with a mouse wheel: pauses short enough to be counted.
  Timer? _bursts;

  @override
  void initState() {
    super.initState();
    if (Platform.environment['LECCHECK_CHECK_BURSTS'] == '1') {
      var tick = 0;
      _bursts = Timer.periodic(const Duration(milliseconds: 30), (_) {
        tick = (tick + 1) % 5;
        if (tick == 0) {
          _controller.stop();
        } else if (!_controller.isAnimating) {
          _controller.repeat();
        }
      });
    }
  }

  @override
  void dispose() {
    _bursts?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF101418),
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        _busy();
        return Align(
          alignment: Alignment(_controller.value * 2 - 1, 0),
          child: const SizedBox(
            width: 40,
            height: 400,
            child: ColoredBox(color: Color(0xFF7CC4FF)),
          ),
        );
      },
    ),
  );
}

/// LECCHECK_CHECK_BUILD_MS: Dart work each frame, like a heavier screen's build.
final _buildMs =
    int.tryParse(Platform.environment['LECCHECK_CHECK_BUILD_MS'] ?? '') ?? 0;

void _busy() {
  if (_buildMs <= 0) return;
  final watch = Stopwatch()..start();
  while (watch.elapsedMicroseconds < _buildMs * 1000) {}
}
