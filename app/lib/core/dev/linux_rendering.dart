import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How LecCheck draws on Linux, from the runner (linux/runner/frame_pacing.cc,
/// channel `com.leccheck.app/rendering`): whether frames follow the display's
/// refresh rate or Flutter's fixed 60 Hz, and what reached the screen.
/// Following the display is experimental and off unless turned on in
/// Settings → Appearance ([setEnabled]); the runner reads that choice when
/// LecCheck starts.
///
/// Flutter's own frame timings ([FrameStats]) count frames *made*; on Linux
/// some are never shown. These numbers come from the compositor
/// (wp_presentation), so they count frames *shown*, next to the frames the
/// runner started, counted the same way.
class LinuxRendering {
  const LinuxRendering({
    required this.displayPacing,
    this.reason,
    required this.refreshHz,
    required this.measured,
    required this.frames,
    required this.seconds,
    required this.discarded,
    this.madeFrames = 0,
    this.madeSeconds = 0,
    this.enabled = false,
    this.startedEnabled = false,
    this.wayland = false,
  });

  factory LinuxRendering.fromMap(Map<Object?, Object?> map) => LinuxRendering(
    displayPacing: map['pacing'] == 'display',
    reason: map['reason'] as String?,
    refreshHz: (map['refreshHz'] as num?)?.toDouble() ?? 0,
    measured: map['measured'] == true,
    frames: (map['frames'] as num?)?.toInt() ?? 0,
    seconds: (map['seconds'] as num?)?.toDouble() ?? 0,
    discarded: (map['discarded'] as num?)?.toInt() ?? 0,
    madeFrames: (map['made'] as num?)?.toInt() ?? 0,
    madeSeconds: (map['madeSeconds'] as num?)?.toDouble() ?? 0,
    enabled: map['enabled'] == true,
    startedEnabled: map['startedEnabled'] == true,
    wayland: map['wayland'] == true,
  );

  static const channel = MethodChannel('com.leccheck.app/rendering');

  /// Only the Linux runner has the channel.
  static bool get available =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Null elsewhere, and when the runner doesn't answer.
  static Future<LinuxRendering?> read() async {
    if (!available) return null;
    try {
      final map = await channel.invokeMapMethod<Object?, Object?>('status');
      return map == null ? null : LinuxRendering.fromMap(map);
    } on Object catch (e) {
      debugPrint('Linux rendering status unavailable: $e');
      return null;
    }
  }

  /// Saves Settings → Appearance's choice for the next start; false when the
  /// runner couldn't.
  static Future<bool> setEnabled(bool enabled) async {
    if (!available) return false;
    try {
      await channel.invokeMethod<void>('setEnabled', enabled);
      return true;
    } on Object catch (e) {
      debugPrint('Linux frame pacing not saved: $e');
      return false;
    }
  }

  /// Starts the screen counts again (with Developer → Reset).
  static Future<void> reset() async {
    if (!available) return;
    try {
      await channel.invokeMethod<void>('reset');
    } on Object catch (e) {
      debugPrint('Linux rendering counts not reset: $e');
    }
  }

  /// Frames follow the display's refresh rate (else Flutter's 60 Hz).
  final bool displayPacing;

  /// Settings → Appearance's choice, as saved now.
  final bool enabled;

  /// The choice when LecCheck started, which this run follows.
  final bool startedEnabled;

  /// A Wayland desktop: the only place frames can follow the display.
  final bool wayland;

  /// The saved choice applies only once LecCheck starts again.
  bool get restartNeeded => enabled != startedEnabled;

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

  /// Frames the compositor dropped for a newer one. Not frames lost:
  /// Hyprland also counts copies replaced within one refresh.
  final int discarded;

  /// Frames the runner started while something moved, counted like [frames]
  /// (a pause leaves the same gap in both). 0 without the runner's vsync.
  final int madeFrames;

  /// How long those frames took.
  final double madeSeconds;

  /// Frames per second on screen while something moved, once there are
  /// enough to say.
  double? get onScreenFps =>
      frames < 10 || seconds <= 0 ? null : frames / seconds;

  /// Frames per second started while something moved; null without the
  /// runner's vsync or before there are enough.
  double? get madeFps =>
      madeFrames < 10 || madeSeconds <= 0 ? null : madeFrames / madeSeconds;

  /// Share of the frames made that never reached the screen; null unless
  /// both are known. Pauses where nothing moved don't count.
  double? get lostShare {
    final fps = onScreenFps;
    final made = madeFps;
    if (fps == null || made == null) return null;
    return (1 - fps / made).clamp(0, 1).toDouble();
  }

  /// Share of the display's refreshes that showed the frame before again
  /// while something moved: 0 at the display's rate, 0.4 for 60 frames a
  /// second on a 100 Hz display. Short pauses where nothing moved count
  /// too; [lostShare] doesn't have that problem.
  double get repeatedShare {
    final fps = onScreenFps;
    if (fps == null || refreshHz <= 0) return 0;
    return (1 - fps / refreshHz).clamp(0, 1).toDouble();
  }

  /// A display faster than 60 Hz that gets only Flutter's 60.
  bool get heldTo60 => !displayPacing && refreshHz > 61;

  /// More than 5% of frames lost, or, without the frames made, of refreshes
  /// repeated.
  bool get stutters => (lostShare ?? repeatedShare) > 0.05;

  String get pacingText => displayPacing
      ? "the display's, ${refreshHz.round()} Hz"
      : "Flutter's 60 Hz (${reason ?? 'no reason given'})";

  /// Null when the compositor can't say.
  String? get screenText {
    if (!measured) return null;
    final fps = onScreenFps;
    if (fps == null) return 'Nothing measured yet';
    final made = madeFps;
    final lost = lostShare;
    if (made != null && lost != null) {
      return '${fps.toStringAsFixed(1)} of ${made.toStringAsFixed(1)} frames '
          'a second reached the screen (${(lost * 100).toStringAsFixed(1)}% lost)';
    }
    return '${fps.round()} fps, '
        '${(repeatedShare * 100).toStringAsFixed(1)}% of refreshes repeated '
        'a frame';
  }

  @override
  String toString() =>
      'pacing $pacingText; on screen ${screenText ?? 'not measured'}'
      '${measured ? '; $discarded discarded' : ''}';
}
