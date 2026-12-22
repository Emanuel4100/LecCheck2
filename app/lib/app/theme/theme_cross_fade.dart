import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Changes LecCheck's colors (light or dark, the color theme, pure black)
/// in one frame, then fades a picture of the old look out over [duration].
///
/// MaterialApp's own theme animation (AnimatedTheme) rebuilds the whole app
/// on each frame of it: 5,000–6,500 widgets with Week open, and on Linux
/// the accessibility tree too, 9–17 ms a frame on a Ryzen 7 8745H. At 100 Hz
/// about half of the frames were lost, and some at 60 Hz. This builds the
/// new look once; the frames after it only change the picture's opacity.
/// Fading the old picture over the new gives the same colors as blending
/// the two themes' colors, so it looks as the animation did.
///
/// With reduced motion ([AppMotion.reduced]) the colors change at once.
class ThemeCrossFade extends StatefulWidget {
  const ThemeCrossFade({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;

  @override
  State<ThemeCrossFade> createState() => _ThemeCrossFadeState();
}

class _ThemeCrossFadeState extends State<ThemeCrossFade>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final _fade = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(_drop);
    });
  late final _opacity = ReverseAnimation(
    CurvedAnimation(parent: _fade, curve: widget.curve),
  );
  ColorScheme? _scheme;

  /// The old look while it fades out.
  ui.Image? _old;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scheme = Theme.of(context).colorScheme;
    final before = _scheme;
    _scheme = scheme;
    if (before == null || before == scheme) return;
    if (AppMotion.of(context).reduced) {
      _fade.stop();
      _drop();
      return;
    }
    // The new theme is building now: the boundary still holds the last
    // frame, with a fade that is still running in it.
    final boundary =
        _boundary.currentContext?.findRenderObject() as _RenderLastFrame?;
    final picture = boundary?.lastFrame(MediaQuery.devicePixelRatioOf(context));
    if (picture == null) return;
    _old?.dispose();
    _old = picture;
    _fade.forward(from: 0);
  }

  void _drop() {
    _old?.dispose();
    _old = null;
  }

  @override
  void dispose() {
    _fade.dispose();
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return _LastFrame(
      key: _boundary,
      // Always a Stack, so the app below keeps its state when the picture
      // comes and goes.
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (old != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: FadeTransition(
                    opacity: _opacity,
                    child: RawImage(image: old, fit: BoxFit.fill),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A [RepaintBoundary] that can give a picture of the last frame it showed.
class _LastFrame extends SingleChildRenderObjectWidget {
  const _LastFrame({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLastFrame();
}

class _RenderLastFrame extends RenderRepaintBoundary {
  /// Null before the first frame. Unlike [toImageSync] this works while
  /// the boundary waits to repaint (its layer keeps the last frame until
  /// then), as it may when the new theme is building.
  ui.Image? lastFrame(double pixelRatio) {
    final layer = this.layer;
    if (!attached || layer is! OffsetLayer || !hasSize || size.isEmpty) {
      return null;
    }
    return layer.toImageSync(Offset.zero & size, pixelRatio: pixelRatio);
  }
}
