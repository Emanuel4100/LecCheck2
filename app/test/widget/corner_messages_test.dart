import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/widgets/corner_messages.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const window = Size(1200, 800);
  late int pressed;
  late int undone;

  /// A page that's one big button, with a message on it.
  Future<void> show(
    WidgetTester tester, {
    String locale = 'en',
    String text = 'Marked as attended',
    bool undo = true,
    bool screenReader = false,
  }) async {
    pressed = undone = 0;
    tester.view
      ..physicalSize = window
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(
          snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(accessibleNavigation: screenReader),
          child: AppMessenger(child: child!),
        ),
        home: Scaffold(
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pressed++,
            child: const SizedBox.expand(child: Text('page')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.text('page'))).showSnackBar(
      SnackBar(
        content: Text(text),
        action: undo
            ? SnackBarAction(label: 'Undo', onPressed: () => undone++)
            : null,
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect box(WidgetTester tester, String text) => tester.getRect(
    find.ancestor(of: find.text(text), matching: find.byType(Material)).first,
  );
  const text = 'Marked as attended';

  group('desktop', () {
    final linux = TargetPlatformVariant.only(TargetPlatform.linux);

    testWidgets('a small box in the bottom corner, as wide as its text', (
      tester,
    ) async {
      await show(tester);
      final withUndo = box(tester, text);
      expect(withUndo.right, window.width - 16);
      expect(withUndo.bottom, window.height - 16);
      expect(withUndo.width, lessThan(420));

      // A shorter text, no button: narrower.
      ScaffoldMessenger.of(tester.element(find.text('page')))
          .removeCurrentSnackBar();
      await show(tester, text: 'Done', undo: false);
      expect(box(tester, 'Done').right, window.width - 16);
      expect(box(tester, 'Done').width, lessThan(withUndo.width / 2));
    }, variant: linux);

    testWidgets('in Hebrew, the left corner', (tester) async {
      await show(tester, locale: 'he');
      expect(box(tester, text).left, 16);
      expect(box(tester, text).right, lessThan(440));
    }, variant: linux);

    testWidgets('a long text wraps instead of growing', (tester) async {
      final long = 'A long message ' * 12;
      await show(tester, text: long);
      expect(box(tester, long).width, 480);
      expect(box(tester, long).height, greaterThan(60));
      expect(tester.takeException(), isNull);
    }, variant: linux);

    testWidgets('the page beside it can be clicked', (tester) async {
      await show(tester);
      final r = box(tester, text);
      await tester.tapAt(Offset(r.left - 40, r.center.dy));
      expect(pressed, 1);
      await tester.tapAt(r.centerLeft + const Offset(6, 0));
      expect(pressed, 1);
    }, variant: linux);

    testWidgets('goes after a few seconds, with Undo too', (tester) async {
      await show(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(text), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      expect(undone, 0);
    }, variant: linux);

    testWidgets('with a screen reader, Undo stays', (tester) async {
      await show(tester, screenReader: true);
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }, variant: linux);

    testWidgets('Undo undoes and closes it', (tester) async {
      await show(tester);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text(text), findsNothing);
    }, variant: linux);
  });

  testWidgets('phones keep the bar across the screen, which goes after a few '
      'seconds too', (tester) async {
    await show(tester);
    expect(box(tester, text).width, greaterThan(window.width - 60));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(text), findsNothing);

    await show(tester, screenReader: true);
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text(text), findsOneWidget);
  }, variant: TargetPlatformVariant.mobile());
}
