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
    int? made,
  }) => LinuxRendering.fromMap({
    'pacing': display ? 'display' : 'flutter',
    if (!display) 'reason': 'turned off (LECCHECK_FRAME_PACING=flutter)',
    'refreshHz': refreshHz,
    'measured': true,
    'frames': frames,
    'seconds': seconds,
    'discarded': 2,
    if (made != null) ...{'made': made, 'madeSeconds': seconds},
  });

  test("at the display's rate, no refresh repeats a frame", () {
    final s = status();
    expect(s.displayPacing, isTrue);
    expect(s.onScreenFps, 100);
    expect(s.repeatedShare, 0);
    expect(s.madeFps, isNull);
    expect(s.lostShare, isNull);
    expect(s.heldTo60, isFalse);
    expect(s.stutters, isFalse);
    expect(s.pacingText, "the display's, 100 Hz");
    expect(s.screenText, '100 fps, 0.0% of refreshes repeated a frame');
    expect(s.toString(), endsWith('; 2 discarded'));
  });

  test('pauses count against frames made too, so they are not stutter', () {
    // 94 shown and 94 made a second: the gaps were pauses, nothing was lost.
    final paused = status(frames: 564, made: 564);
    expect(paused.repeatedShare, closeTo(0.06, 1e-9));
    expect(paused.lostShare, 0);
    expect(paused.stutters, isFalse);
    expect(
      paused.screenText,
      '94.0 of 94.0 frames a second reached the screen (0.0% lost)',
    );

    // 94 shown of 100 made: 6% never reached the screen.
    final lost = status(frames: 564, made: 600);
    expect(lost.madeFps, 100);
    expect(lost.lostShare, closeTo(0.06, 1e-9));
    expect(lost.stutters, isTrue);
    expect(
      lost.screenText,
      '94.0 of 100.0 frames a second reached the screen (6.0% lost)',
    );
  });

  test('Flutter\'s 60 Hz on a 100 Hz display repeats 40% of refreshes', () {
    final s = status(display: false, frames: 360);
    expect(s.onScreenFps, 60);
    expect(s.repeatedShare, closeTo(0.4, 1e-9));
    expect(s.heldTo60, isTrue);
    expect(s.stutters, isTrue);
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

  test('the Settings choice, and when it applies', () {
    final fresh = LinuxRendering.fromMap({'pacing': 'flutter'});
    expect(fresh.enabled, isFalse);
    expect(fresh.startedEnabled, isFalse);
    expect(fresh.wayland, isFalse);
    expect(fresh.restartNeeded, isFalse);

    final turnedOn = LinuxRendering.fromMap({
      'pacing': 'flutter',
      'reason': 'not turned on (Settings → Appearance)',
      'enabled': true,
      'startedEnabled': false,
      'wayland': true,
    });
    expect(turnedOn.enabled, isTrue);
    expect(turnedOn.wayland, isTrue);
    expect(turnedOn.restartNeeded, isTrue);
  });

  test('saves the choice through the runner, on Linux only', () async {
    final sent = <Object?>[];
    messenger.setMockMethodCallHandler(LinuxRendering.channel, (call) async {
      sent.add('${call.method} ${call.arguments}');
      return null;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await LinuxRendering.setEnabled(true), isFalse);
    expect(sent, isEmpty);

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(await LinuxRendering.setEnabled(true), isTrue);
    expect(sent, ['setEnabled true']);

    messenger.setMockMethodCallHandler(LinuxRendering.channel, (call) async {
      throw PlatformException(code: 'not-saved');
    });
    expect(await LinuxRendering.setEnabled(false), isFalse);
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
