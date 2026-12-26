import 'package:material_ui/material_ui.dart';

import '../../app/theme/motion.dart';
import '../../app/widgets/mini_week.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';

// The guide's pictures: each step plays its own move, over and over. They
// say nothing the text beside them doesn't, so screen readers skip them.

/// A made-up week, for the pictures.
const _sampleDays = [7, 1, 2, 3, 4];
const _sample = [
  MiniWeekBlock(weekday: 7, startMin: 600, endMin: 720, colorKey: 'ocean'),
  MiniWeekBlock(weekday: 7, startMin: 840, endMin: 930, colorKey: 'teal'),
  MiniWeekBlock(weekday: 1, startMin: 720, endMin: 840, colorKey: 'sun'),
  MiniWeekBlock(weekday: 2, startMin: 630, endMin: 750, colorKey: 'grape'),
  MiniWeekBlock(weekday: 2, startMin: 840, endMin: 930, colorKey: 'ocean'),
  MiniWeekBlock(weekday: 3, startMin: 540, endMin: 660, colorKey: 'teal'),
  MiniWeekBlock(weekday: 4, startMin: 600, endMin: 720, colorKey: 'mint'),
  MiniWeekBlock(weekday: 4, startMin: 960, endMin: 1020, colorKey: 'grape'),
];

/// A value moving through [stops], given as (time, value): still before the
/// first and after the last, eased by [curve] between two of them.
double _at(
  double t,
  List<(double, double)> stops, [
  Curve curve = Curves.easeInOut,
]) {
  if (t <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    final (from, a) = stops[i - 1];
    final (to, b) = stops[i];
    if (t <= to) return a + (b - a) * curve.transform((t - from) / (to - from));
  }
  return stops.last.$2;
}

/// Runs a picture's clock from 0 to 1 over and over. It stands at [rest],
/// the moment that says it all, while [playing] is off or when the system
/// asks for less motion.
class _Loop extends StatefulWidget {
  const _Loop({
    required this.duration,
    required this.rest,
    required this.builder,
    this.playing = true,
  });

  final Duration duration;
  final double rest;
  final bool playing;
  final Widget Function(BuildContext context, Animation<double> clock) builder;

  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(_Loop old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing) _play();
  }

  void _play() {
    if (!widget.playing || AppMotion.of(context).reduced) {
      _clock
        ..stop()
        ..value = widget.rest;
    } else if (!_clock.isAnimating) {
      _clock
        ..value = 0
        ..repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _clock);
}

/// Step 1, a screenshot of a timetable: a frame closes on the week, a flash,
/// and the picture is there.
class TimetableSketch extends StatelessWidget {
  const TimetableSketch({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final toEnd = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final screen = Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outline, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bar(width: 70, color: scheme.onSurface.withValues(alpha: 0.25)),
          const SizedBox(height: 10),
          const MiniWeek(
            days: _sampleDays,
            blocks: _sample,
            hourHeight: 18,
            labels: false,
          ),
        ],
      ),
    );
    const photo = _Photo(
      width: 104,
      padding: 8,
      week: MiniWeek(
        days: _sampleDays,
        blocks: _sample,
        hourHeight: 10,
        labels: false,
      ),
    );
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: 292,
          child: _Loop(
            duration: const Duration(seconds: 5),
            rest: 0.8,
            builder: (context, clock) => AnimatedBuilder(
              animation: clock,
              builder: (context, _) {
                final t = clock.value;
                final taken = _at(t, const [
                  (0.40, 0),
                  (0.58, 1),
                ], Curves.easeOutBack);
                return Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: screen,
                    ),
                    // Around the week, a little past the screen's sides.
                    Positioned(
                      top: 32,
                      bottom: 20,
                      width: 236,
                      child: Opacity(
                        opacity: _at(t, const [
                          (0, 0),
                          (0.12, 1),
                          (0.94, 1),
                          (1, 0),
                        ]),
                        child: Transform.scale(
                          scale: _at(t, const [
                            (0, 1.2),
                            (0.28, 1),
                          ], Curves.easeOut),
                          child: CustomPaint(painter: _Corners(scheme.primary)),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      bottom: 14,
                      width: 220,
                      child: Opacity(
                        opacity: _at(t, [
                          (0.32, 0),
                          (0.35, dark ? 0.4 : 0.9),
                          (0.46, 0),
                        ]),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                          ),
                        ),
                      ),
                    ),
                    // As big as the week it was taken of, then aside.
                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: Opacity(
                        opacity: _at(t, const [
                          (0.37, 0),
                          (0.40, 1),
                          (0.94, 1),
                          (1, 0),
                        ]),
                        child: Transform.translate(
                          offset: Offset(-94 * toEnd, -56) * (1 - taken),
                          child: Transform.rotate(
                            angle: 0.09 * taken * toEnd,
                            child: Transform.scale(
                              scale: 1.85 - 0.85 * taken,
                              child: photo,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 2, in the chat: the instructions pasted, the picture attached, sent,
/// and the chatbot writes its answer. The three moves are named below, each
/// lit while it happens.
class ChatSketch extends StatelessWidget {
  const ChatSketch({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mine = scheme.onPrimaryContainer.withValues(alpha: 0.3);
    final faint = scheme.onSurface.withValues(alpha: 0.12);
    const thumbnail = MiniWeek(
      days: _sampleDays,
      blocks: _sample,
      hourHeight: 4,
      labels: false,
    );

    Widget move(String label, double lit) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: Color.lerp(scheme.surfaceContainerHigh, scheme.primary, lit),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: theme.textTheme.labelLarge?.copyWith(
          color: Color.lerp(scheme.onSurface, scheme.onPrimary, lit),
        ),
      ),
    );
    double lit(double t, double from, double to) =>
        _at(t, [(from, 0), (from + 0.02, 1), (to - 0.02, 1), (to, 0)]);

    return ExcludeSemantics(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: _Loop(
            duration: const Duration(seconds: 8),
            rest: 0.9,
            builder: (context, clock) => AnimatedBuilder(
              animation: clock,
              builder: (context, _) {
                final t = clock.value;
                // Pasted at 0.07, attached at 0.21, sent at 0.42.
                final sent = _at(t, const [(0.42, 0), (0.45, 1)]);
                final pasted = _at(t, const [
                  (0.07, 0),
                  (0.12, 1),
                ], Curves.easeOut);
                final attached = _at(t, const [
                  (0.21, 0),
                  (0.30, 1),
                ], Curves.easeOutBack);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 230,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: scheme.outlineVariant,
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        children: [
                          PositionedDirectional(
                            end: 10,
                            top: 10,
                            child: _Appear(
                              shown: _at(t, const [
                                (0.43, 0),
                                (0.50, 1),
                                (0.96, 1),
                                (1, 0),
                              ], Curves.easeOut),
                              from: t < 0.9 ? 100 : 0,
                              child: _Bubble(
                                mine: true,
                                width: 190,
                                child: Row(
                                  children: [
                                    const _Photo(
                                      width: 54,
                                      padding: 4,
                                      flat: true,
                                      week: thumbnail,
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (final w in const [
                                          94.0,
                                          78.0,
                                          58.0,
                                        ])
                                          _Bar(width: w, color: mine),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            start: 10,
                            top: 80,
                            child: Opacity(
                              opacity: _at(t, const [
                                (0.51, 0),
                                (0.53, 1),
                                (0.65, 1),
                                (0.66, 0),
                              ]),
                              child: _Bubble(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0; i < 3; i++)
                                      _Dot(
                                        color: scheme.onSurfaceVariant,
                                        // One after another.
                                        lift: _at(
                                          (t - 0.53 - i * 0.008) % 0.045,
                                          const [
                                            (0, 0),
                                            (0.011, 1),
                                            (0.022, 0),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            start: 10,
                            top: 76,
                            child: _Appear(
                              shown: _at(t, const [
                                (0.65, 0),
                                (0.68, 1),
                                (0.96, 1),
                                (1, 0),
                              ]),
                              from: t < 0.9 ? 10 : 0,
                              child: _Bubble(
                                width: 190,
                                child: _File(
                                  lines: const [110, 84],
                                  written: _at(t, const [
                                    (0.68, 0),
                                    (0.80, 2),
                                  ], Curves.linear),
                                ),
                              ),
                            ),
                          ),
                          // Where the message is written.
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 8,
                            height: 48,
                            child: Container(
                              padding: const EdgeInsetsDirectional.only(
                                start: 8,
                                end: 5,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: scheme.outline),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      children: [
                                        Opacity(
                                          opacity: t < 0.42 ? 1 - pasted : sent,
                                          child: Padding(
                                            padding:
                                                const EdgeInsetsDirectional.only(
                                                  start: 8,
                                                ),
                                            child: _Bar(
                                              width: 120,
                                              color: faint,
                                            ),
                                          ),
                                        ),
                                        PositionedDirectional(
                                          start: 60,
                                          child: Opacity(
                                            opacity: pasted * (1 - sent),
                                            child: Transform.translate(
                                              offset: Offset(
                                                0,
                                                14 * (1 - pasted) - 30 * sent,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  for (final w in const [
                                                    140.0,
                                                    118.0,
                                                    84.0,
                                                  ])
                                                    _Bar(
                                                      width: w,
                                                      margin: 2,
                                                      color: scheme.primary,
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Opacity(
                                          opacity:
                                              attached.clamp(0, 1) * (1 - sent),
                                          child: Transform.translate(
                                            offset: Offset(
                                              0,
                                              -64 * (1 - attached) - 30 * sent,
                                            ),
                                            child: Transform.scale(
                                              scale: 1.4 - 0.4 * attached,
                                              child: const _Photo(
                                                width: 48,
                                                padding: 3,
                                                flat: true,
                                                week: thumbnail,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Transform.scale(
                                    scale: _at(t, const [
                                      (0.35, 1),
                                      (0.39, 1.18),
                                      (0.42, 0.86),
                                      (0.46, 1),
                                    ]),
                                    child: CircleAvatar(
                                      radius: 18,
                                      backgroundColor: scheme.primary,
                                      child: Icon(
                                        LecIcons.send,
                                        size: 20,
                                        color: scheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          move(l.timetableMovePaste, lit(t, 0.05, 0.21)),
                          move(l.timetableMoveAttach, lit(t, 0.20, 0.36)),
                          move(l.timetableMoveSend, lit(t, 0.35, 0.50)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 3: the answer's Copy button is tapped, and the file flies past
/// [text] onto the real [label] button, which lights up.
class AnswerGuide extends StatefulWidget {
  const AnswerGuide({
    super.key,
    required this.text,
    required this.label,
    required this.onPaste,
    this.playing = true,
  });

  final Widget text;
  final String label;
  final VoidCallback onPaste;

  /// Off once there's an answer to look at.
  final bool playing;

  @override
  State<AnswerGuide> createState() => _AnswerGuideState();
}

class _AnswerGuideState extends State<AnswerGuide> {
  final _stage = GlobalKey();
  final _copy = GlobalKey();
  final _paste = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _Loop(
      duration: const Duration(seconds: 5),
      rest: 0.95,
      playing: widget.playing,
      builder: (context, clock) => Stack(
        key: _stage,
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Center(
                  child: SizedBox(
                    width: 300,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Bubble(
                          width: 262,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Bar(
                                width: 130,
                                color: scheme.onSurface.withValues(alpha: 0.2),
                              ),
                              const SizedBox(height: 4),
                              const _File(lines: [150, 112, 172, 90]),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedBuilder(
                          animation: clock,
                          builder: (context, child) {
                            final t = clock.value;
                            final ring = _at(t, const [
                              (0.13, 0),
                              (0.28, 1),
                            ], Curves.easeOut);
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (ring > 0 && ring < 1)
                                  Positioned.fill(
                                    child: Transform.scale(
                                      scale: 0.9 + 0.9 * ring,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: scheme.primary.withValues(
                                              alpha: 1 - ring,
                                            ),
                                            width: 3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Transform.scale(
                                  scale: _at(t, const [
                                    (0.08, 1),
                                    (0.13, 0.8),
                                    (0.19, 1),
                                  ]),
                                  child: child,
                                ),
                              ],
                            );
                          },
                          child: CircleAvatar(
                            key: _copy,
                            radius: 18,
                            backgroundColor: scheme.primary,
                            child: Icon(
                              LecIcons.copy,
                              size: 18,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              widget.text,
              const SizedBox(height: 20),
              AnimatedBuilder(
                animation: clock,
                builder: (context, child) {
                  final t = clock.value;
                  final glow = _at(t, const [
                    (0.55, 0),
                    (0.76, 1),
                  ], Curves.easeOut);
                  return Transform.scale(
                    scale: _at(t, const [(0.55, 1), (0.60, 1.03), (0.70, 1)]),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        shadows: [
                          if (glow > 0 && glow < 1)
                            BoxShadow(
                              color: scheme.primary.withValues(
                                alpha: 0.45 * (1 - glow),
                              ),
                              spreadRadius: 14 * glow,
                            ),
                        ],
                      ),
                      child: child,
                    ),
                  );
                },
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: widget.onPaste,
                  icon: Icon(LecIcons.paste, key: _paste),
                  label: Text(widget.label),
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Flow(
                  clipBehavior: Clip.none,
                  delegate: _Flight(
                    clock: clock,
                    stage: _stage,
                    from: _copy,
                    to: _paste,
                  ),
                  children: [
                    Container(
                      width: 44,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: _paper(scheme, 8),
                      child: Text(
                        '{ }',
                        textDirection: TextDirection.ltr,
                        textScaler: TextScaler.noScaling,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The copied file, from the middle of [from] to the middle of [to]: read
/// while painting, so it lands on the button however the text wraps.
class _Flight extends FlowDelegate {
  const _Flight({
    required this.clock,
    required this.stage,
    required this.from,
    required this.to,
  }) : super(repaint: clock);

  final Animation<double> clock;
  final GlobalKey stage;
  final GlobalKey from;
  final GlobalKey to;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    final t = clock.value;
    final opacity = _at(t, const [(0.18, 0), (0.23, 1), (0.52, 1), (0.57, 0)]);
    final area = stage.currentContext?.findRenderObject();
    final start = _middle(from, area);
    final end = _middle(to, area);
    if (opacity == 0 || start == null || end == null) return;
    // Up out of the button, a moment to be seen, then down.
    final side = end.dx >= start.dx ? 1.0 : -1.0;
    final out = _at(t, const [(0.18, 0), (0.27, 1)], Curves.easeOutBack);
    final down = _at(t, const [(0.31, 0), (0.53, 1)], Curves.easeInOutCubic);
    final lifted = start + Offset(56 * side, -6) * out;
    final at = Offset.lerp(lifted, end, down)!;
    final scale = (0.5 + 0.5 * out) * (1 - 0.45 * down);
    final size = context.getChildSize(0)!;
    context.paintChild(
      0,
      opacity: opacity,
      transform: Matrix4.translationValues(at.dx, at.dy, 0)
        ..rotateZ(0.08 * side * (2 * down - 1))
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1),
    );
  }

  static Offset? _middle(GlobalKey key, RenderObject? area) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || area == null) return null;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: area);
  }

  @override
  bool shouldRepaint(_Flight old) =>
      old.clock != clock ||
      old.stage != stage ||
      old.from != from ||
      old.to != to;
}

/// Rises into place from [from] below while it fades in.
class _Appear extends StatelessWidget {
  const _Appear({required this.shown, required this.from, required this.child});

  final double shown;
  final double from;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: shown,
    child: Transform.translate(
      offset: Offset(0, from * (1 - shown)),
      child: child,
    ),
  );
}

/// The four corners of a camera's frame.
class _Corners extends CustomPainter {
  const _Corners(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 22.0;
    const round = Radius.circular(8);
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, arm)
        ..lineTo(0, 8)
        ..arcToPoint(const Offset(8, 0), radius: round)
        ..lineTo(arm, 0)
        ..moveTo(w - arm, 0)
        ..lineTo(w - 8, 0)
        ..arcToPoint(Offset(w, 8), radius: round)
        ..lineTo(w, arm)
        ..moveTo(w, h - arm)
        ..lineTo(w, h - 8)
        ..arcToPoint(Offset(w - 8, h), radius: round)
        ..lineTo(w - arm, h)
        ..moveTo(arm, h)
        ..lineTo(8, h)
        ..arcToPoint(Offset(0, h - 8), radius: round)
        ..lineTo(0, h - arm),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_Corners old) => old.color != color;
}

/// A picture of the week: [flat] in a chat, lifted when just taken.
class _Photo extends StatelessWidget {
  const _Photo({
    required this.width,
    required this.padding,
    required this.week,
    this.flat = false,
  });

  final double width;
  final double padding;
  final bool flat;
  final Widget week;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    padding: EdgeInsets.all(padding),
    decoration: _paper(
      Theme.of(context).colorScheme,
      flat ? 6 : 10,
      lifted: !flat,
    ),
    child: week,
  );
}

/// A sheet lying on the page, plain to see on a light or a dark one.
BoxDecoration _paper(ColorScheme scheme, double radius, {bool lifted = true}) {
  final dark = scheme.brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? scheme.surfaceContainerHighest : Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: lifted && dark ? Border.all(color: scheme.outline) : null,
    boxShadow: [
      if (lifted)
        BoxShadow(
          color: scheme.shadow.withValues(alpha: 0.24),
          offset: const Offset(0, 4),
          blurRadius: 14,
        ),
    ],
  );
}

/// A message in the chat: the student's ([mine]) or the chatbot's.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.child, this.width, this.mine = false});

  final Widget child;
  final double? width;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const round = Radius.circular(16);
    const corner = Radius.circular(4);
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: mine ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadiusDirectional.only(
          topStart: round,
          topEnd: round,
          bottomStart: mine ? round : corner,
          bottomEnd: mine ? corner : round,
        ),
      ),
      child: child,
    );
  }
}

/// The chatbot's answer, a file in any language: braces around lines, of
/// which [written] are there (all of them by default).
class _File extends StatelessWidget {
  const _File({required this.lines, this.written = double.infinity});

  final List<double> lines;
  final double written;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final code = theme.textTheme.titleSmall?.copyWith(
      color: scheme.primary,
      height: 1,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('{', style: code, textScaler: TextScaler.noScaling),
            for (final (i, w) in lines.indexed)
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: _Bar(
                  width: w * (written - i).clamp(0, 1),
                  color: scheme.onSurface.withValues(alpha: 0.2),
                ),
              ),
            Text('}', style: code, textScaler: TextScaler.noScaling),
          ],
        ),
      ),
    );
  }
}

/// One of the dots of a chatbot that's writing.
class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.lift});

  final Color color;
  final double lift;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
    child: Transform.translate(
      offset: Offset(0, -3 * lift),
      child: CircleAvatar(radius: 3.5, backgroundColor: color),
    ),
  );
}

/// A line of text, as a picture.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.color, this.margin = 3});

  final double width;
  final double margin;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 7,
    margin: EdgeInsets.symmetric(vertical: margin),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
