import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/dev/linux_rendering.dart';
import 'package:leccheck/features/settings/frame_pacing_tile.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Appearance's experimental "Smooth on fast screens" (Linux).
void main() {
  final linux = TargetPlatformVariant.only(TargetPlatform.linux);

  Future<void> pumpTile(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: Scaffold(body: FramePacingTile()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A runner that started with [startedEnabled] and saves what it's sent.
  List<Object?> fakeRunner(
    WidgetTester tester, {
    bool startedEnabled = false,
    bool wayland = true,
  }) {
    final saved = <Object?>[];
    var enabled = startedEnabled;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      LinuxRendering.channel,
      (call) async {
        switch (call.method) {
          case 'status':
            return {
              'pacing': enabled && startedEnabled && wayland
                  ? 'display'
                  : 'flutter',
              'enabled': enabled,
              'startedEnabled': startedEnabled,
              'wayland': wayland,
            };
          case 'setEnabled':
            saved.add(call.arguments);
            enabled = call.arguments as bool;
            return null;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        LinuxRendering.channel,
        null,
      ),
    );
    return saved;
  }

  bool switchValue(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch)).value;

  testWidgets('off by default; turning it on applies at the next start', (
    tester,
  ) async {
    final saved = fakeRunner(tester);
    await pumpTile(tester);
    expect(find.text('Smooth on fast screens'), findsOneWidget);
    expect(find.text('Experimental'), findsOneWidget);
    expect(switchValue(tester), isFalse);
    expect(find.textContaining('next time'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(saved, [true]);
    expect(switchValue(tester), isTrue);
    expect(
      find.text('Takes effect the next time LecCheck starts.'),
      findsOneWidget,
    );

    // Back to what this run uses: nothing to wait for.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(saved, [true, false]);
    expect(find.textContaining('next time'), findsNothing);
  }, variant: linux);

  testWidgets('on X11 it says why it can\'t be turned on', (tester) async {
    fakeRunner(tester, wayland: false);
    await pumpTile(tester);
    expect(find.text('Works only on a Wayland desktop.'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  }, variant: linux);

  testWidgets('hidden without the Linux runner', (tester) async {
    await pumpTile(tester);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Smooth on fast screens'), findsNothing);
  }, variant: linux);

  testWidgets('hidden on other platforms', (tester) async {
    fakeRunner(tester);
    await pumpTile(tester);
    expect(find.byType(Switch), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
