import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/update_controller.dart';
import 'package:leccheck/features/settings/update_notices.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(ProviderContainer c, Widget child) => UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [child, const UpdateClosingCover()],
        ),
      ),
    ),
  );

  testWidgets('"Updating LecCheck…" covers the window while closing', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await tester.pumpWidget(app(c, const Text('Home')));
    expect(find.text('Updating LecCheck…'), findsNothing);

    c.read(updateClosingProvider.notifier).set(true);
    await tester.pump();
    expect(find.text('Updating LecCheck…'), findsOneWidget);
    expect(find.text('It opens again in a few seconds.'), findsOneWidget);
  });

  testWidgets('after an update: "Updated to" with What\'s new', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      app(
        c,
        Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );

    showInstalledNotice(
      context,
      const InstalledUpdate(
        version: '2.2.0',
        notesUrl: 'https://example.com/notes',
        installed: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Updated to 2.2.0'), findsOneWidget);
    expect(find.text("What's new"), findsOneWidget);

    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    showInstalledNotice(
      context,
      const InstalledUpdate(version: '2.2.0', notesUrl: null, installed: false),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("The update to 2.2.0 didn't install. You can try again."),
      findsOneWidget,
    );
    expect(find.text("What's new"), findsNothing);
  });
}
