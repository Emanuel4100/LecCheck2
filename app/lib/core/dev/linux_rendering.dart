import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How LecCheck draws on Linux, from the runner (linux/runner/frame_pacing.cc,
/// channel `com.leccheck.app/rendering`): whether frames follow the display's
/// refresh rate or Flutter's fixed 60 Hz, and what reached the screen.
///
/// Flutter's own frame timings ([FrameStats]) count frames *made*; on Linux
/// some are never shown. These numbers come from the compositor
/// (wp_presentation), so they count frames *shown*.
class LinuxRendering {
  const LinuxRendering({
    required this.displayPacing,
    this.reason,
    required this.refreshHz,
    required this.measured,
    required this.frames,
    required this.seconds,
    required this.discarded,
  });

  factory LinuxRendering.fromMap(Map<Object?, Object?> map) => LinuxRendering(
    displayPacing: map['pacing'] == 'display',
    reason: map['reason'] as String?,
    refreshHz: (map['refreshHz'] as num?)?.toDouble() ?? 0,
    measured: map['measured'] == true,
    frames: (map['frames'] as num?)?.toInt() ?? 0,
    seconds: (map['seconds'] as num?)?.toDouble() ?? 0,
    discarded: (map['discarded'] as num?)?.toInt() ?? 0,
  );

  static const channel = MethodChannel('com.leccheck.app/rendering');

  /// Only the Linux runner has the channel.
  static bool get enabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Null elsewhere, and when the runner doesn't answer.
  static Future<LinuxRendering?> read() async {
    if (!enabled) return null;
    try {
      final map = await channel.invokeMapMethod<Object?, Object?>('status');
      return map == null ? null : LinuxRendering.fromMap(map);
    } on Object catch (e) {
      debugPrint('Linux rendering status unavailable: $e');
      return null;
    }
  }

  /// Starts the screen counts again (with Developer → Reset).
  static Future<void> reset() async {
    if (!enabled) return;
    try {
      await channel.invokeMethod<void>('reset');
    } on Object catch (e) {
      debugPrint('Linux rendering counts not reset: $e');
    }
  }

  /// Frames follow the display's refresh rate (else Flutter's 60 Hz).
  final bool displayPacing;

  /// Why frames don't follow the display, when they don't.
  final String? reason;

  /// The display's refresh rate; 0 when unknown.
  final double refreshHz;

  /// Whether the compositor says when frames are shown (wp_presentation).
  final bool measured;

  /// Frames shown while something moved.
  final int frames;

  /// How long those frames were on screen.
  final double seconds;

  /// Frames replaced before they were shown.
  final int discarded;

  /// Frames per second on screen while something moved, once there are
  /// enough to say.
  double? get onScreenFps =>
      frames < 10 || seconds <= 0 ? null : frames / seconds;

  /// Share of the display's refreshes that showed the frame before again
  /// while something moved: 0 at the display's rate, 0.4 for 60 frames a
  /// second on a 100 Hz display.
  double get repeatedShare {
    final fps = onScreenFps;
    if (fps == null || refreshHz <= 0) return 0;
    return (1 - fps / refreshHz).clamp(0, 1).toDouble();
  }

  /// A display faster than 60 Hz that gets only Flutter's 60.
  bool get heldTo60 => !displayPacing && refreshHz > 61;

  String get pacingText => displayPacing
      ? "the display's, ${refreshHz.round()} Hz"
      : "Flutter's 60 Hz (${reason ?? 'no reason given'})";

  /// Null when the compositor can't say.
  String? get screenText {
    if (!measured) return null;
    final fps = onScreenFps;
    if (fps == null) return 'Nothing measured yet';
    return '${fps.round()} fps, '
        '${(repeatedShare * 100).toStringAsFixed(1)}% of refreshes repeated '
        'a frame, $discarded discarded';
  }

  @override
  String toString() =>
      'pacing $pacingText; on screen ${screenText ?? 'not measured'}';
}
