import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/dev/linux_rendering.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(LinuxRendering.channel, null);
  });

  LinuxRendering status({
    bool display = true,
    double refreshHz = 100,
    int frames = 600,
    double seconds = 6,
  }) => LinuxRendering.fromMap({
    'pacing': display ? 'display' : 'flutter',
    if (!display) 'reason': 'turned off (LECCHECK_FRAME_PACING=flutter)',
    'refreshHz': refreshHz,
    'measured': true,
    'frames': frames,
    'seconds': seconds,
    'discarded': 2,
  });

  test("at the display's rate, no refresh repeats a frame", () {
    final s = status();
    expect(s.displayPacing, isTrue);
    expect(s.onScreenFps, 100);
    expect(s.repeatedShare, 0);
    expect(s.heldTo60, isFalse);
    expect(s.pacingText, "the display's, 100 Hz");
    expect(
      s.screenText,
      '100 fps, 0.0% of refreshes repeated a frame, 2 discarded',
    );
  });

  test('Flutter\'s 60 Hz on a 100 Hz display repeats 40% of refreshes', () {
    final s = status(display: false, frames: 360);
    expect(s.onScreenFps, 60);
    expect(s.repeatedShare, closeTo(0.4, 1e-9));
    expect(s.heldTo60, isTrue);
    expect(
      s.pacingText,
      "Flutter's 60 Hz (turned off (LECCHECK_FRAME_PACING=flutter))",
    );
  });

  test('says nothing about the screen until enough frames were shown', () {
    expect(status(frames: 9, seconds: 0.09).onScreenFps, isNull);
    expect(status(frames: 9, seconds: 0.09).screenText, 'Nothing measured yet');
    final unmeasured = LinuxRendering.fromMap({'pacing': 'flutter'});
    expect(unmeasured.screenText, isNull);
    expect(unmeasured.refreshHz, 0);
    expect(unmeasured.heldTo60, isFalse);
  });

  test('reads and resets the runner on Linux only', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(LinuxRendering.channel, (call) async {
      calls.add(call.method);
      return call.method == 'status'
          ? {'pacing': 'display', 'refreshHz': 144.0, 'measured': true}
          : null;
    });

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(await LinuxRendering.read(), isNull);
    await LinuxRendering.reset();
    expect(calls, isEmpty);

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final read = await LinuxRendering.read();
    expect(read?.displayPacing, isTrue);
    expect(read?.refreshHz, 144);
    await LinuxRendering.reset();
    expect(calls, ['status', 'reset']);
  });

  test('a runner without the channel, or one that fails, gives null', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(await LinuxRendering.read(), isNull);
    await LinuxRendering.reset();

    messenger.setMockMethodCallHandler(LinuxRendering.channel, (call) async {
      throw PlatformException(code: 'broken');
    });
    expect(await LinuxRendering.read(), isNull);
    await LinuxRendering.reset();
  });
}
