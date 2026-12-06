import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/format.dart';
import 'package:leccheck/app/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class _Probe extends StatelessWidget {
  const _Probe(this.seen);

  final List<WindowSize> seen;

  @override
  Widget build(BuildContext context) {
    seen.add(WindowSize.of(context));
    return const SizedBox();
  }
}

void main() {
  testWidgets('WindowSize.of rebuilds only when the size class changes', (
    tester,
  ) async {
    final seen = <WindowSize>[];
    Widget at(double width) => MediaQuery(
      data: MediaQueryData(size: Size(width, 800)),
      child: WindowSizeScope(child: _ProbeHolder(seen)),
    );

    await tester.pumpWidget(at(900));
    await tester.pumpWidget(at(950));
    await tester.pumpWidget(at(1000));
    expect(seen, [WindowSize.expanded]);

    await tester.pumpWidget(at(500));
    expect(seen, [WindowSize.expanded, WindowSize.compact]);
  });

  test('Fmt.shared reuses the formatter until its settings change', () {
    final a = Fmt.shared('en', use24h: true);
    expect(identical(a, Fmt.shared('en', use24h: true)), isTrue);
    expect(identical(a, Fmt.shared('en', use24h: false)), isFalse);
    expect(identical(a, Fmt.shared('he', use24h: true)), isFalse);
  });
}

/// Keeps the probe the same widget instance across pumps, as the app's
/// routes are, so it rebuilds only through its dependency.
class _ProbeHolder extends StatefulWidget {
  const _ProbeHolder(this.seen);

  final List<WindowSize> seen;

  @override
  State<_ProbeHolder> createState() => _ProbeHolderState();
}

class _ProbeHolderState extends State<_ProbeHolder> {
  late final Widget _probe = _Probe(widget.seen);

  @override
  Widget build(BuildContext context) => _probe;
}
