import 'package:material_ui/material_ui.dart';

/// The LecCheck mark, "Month": a month of class days, one square per class;
/// the ones attended draw a check. A rounded tile filled with the theme's
/// primary→tertiary gradient, the squares in its on-primary color. Same
/// geometry as the app icon (`design/make_app_icon.py`).
class LecLogo extends StatelessWidget {
  const LecLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _LogoPainter(
          start: scheme.primary,
          end: scheme.tertiary,
          ink: scheme.onPrimary,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.start, required this.end, required this.ink});

  final Color start;
  final Color end;
  final Color ink;

  /// The squares that draw the check, as (column, row) on the 5 × 4 grid.
  static const _check = {(0, 2), (1, 3), (2, 2), (3, 1), (4, 0)};

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // The icon's tile: 896 of 1024 with corners of 216.
    final tile = s * 0.875;
    final inset = (s - tile) / 2;
    final rect = Rect.fromLTWH(inset, inset, tile, tile);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(tile * 0.241)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ).createShader(rect),
    );

    // The mark is drawn on a 256-unit grid (pitch 48, squares 40, corners
    // 10) and placed at 2.52 × on the 1024 icon, 6 above the centre.
    final unit = s / 1024 * 2.52;
    final cx = s / 2;
    final cy = s * 506 / 1024;
    final on = Paint()..color = ink;
    final faint = Paint()..color = ink.withValues(alpha: 0.25);
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 5; col++) {
        final center = Offset(
          cx + (col - 2) * 48 * unit,
          cy + (row - 1.5) * 48 * unit,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center,
              width: 40 * unit,
              height: 40 * unit,
            ),
            Radius.circular(10 * unit),
          ),
          _check.contains((col, row)) ? on : faint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.start != start || old.end != end || old.ink != ink;
}
