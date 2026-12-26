import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/format.dart';
import 'package:leccheck/app/theme/app_theme.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/app/widgets/mini_week.dart';
import 'package:leccheck/core/backup/timetable_import.dart';
import 'package:leccheck/core/icons/lec_icons.dart';
import 'package:leccheck/features/settings/timetable_import_page.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The prompt's example with [change] applied, as a chatbot's reply.
String _reply(void Function(Map<String, dynamic>) change) {
  final json = jsonDecode(timetableExample) as Map<String, dynamic>;
  change(json);
  return jsonEncode(json);
}

Map<String, dynamic> _lecture(Map<String, dynamic> json) =>
    ((json['courses'] as List).first as Map<String, dynamic>)['meetings'][0]
        as Map<String, dynamic>;

final _replyBox = find.widgetWithText(TextField, "Chatbot's reply");

/// The clipboard, as the page sees it.
String? _clipboard;

/// The page, with its pictures standing still (they'd never settle) unless
/// they're what's tested.
Future<void> _open(
  WidgetTester tester, {
  bool moving = false,
  String locale = 'en',
}) async {
  if (!moving) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  _clipboard = null;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          _clipboard = (call.arguments as Map)['text'] as String?;
        case 'Clipboard.getData':
          return _clipboard == null ? null : {'text': _clipboard};
      }
      return null;
    },
  );
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.build(
          preset: ThemePreset.paper,
          brightness: Brightness.light,
        ),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale(locale),
        builder: (context, child) =>
            FmtScope(fmt: Fmt(locale, use24h: true), child: child!),
        home: const TimetableImportPage(),
      ),
    ),
  );
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Next'));
  await tester.pumpAndSettle();
}

/// Through the wizard with [reply] typed in, to its check.
Future<void> _pump(WidgetTester tester, String reply) async {
  await _open(tester);
  await _next(tester);
  await _next(tester);
  await tester.enterText(_replyBox, reply);
  await tester.pump();
  await _next(tester);
  expect(find.text('Check it'), findsOneWidget);
}

bool _canAdd(WidgetTester tester) =>
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Add semester'))
        .onPressed !=
    null;

void main() {
  testWidgets('a step at a time, with Back', (tester) async {
    await _open(tester);
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('Get a picture of your timetable'), findsOneWidget);
    await _next(tester);
    expect(find.text('Send it to a chatbot'), findsOneWidget);
    for (final chatbot in ['ChatGPT', 'Gemini', 'Claude']) {
      expect(find.text(chatbot), findsOneWidget);
    }
    await tester.tap(find.text('Copy instructions'));
    await tester.pump();
    expect(_clipboard, timetablePrompt);

    await _next(tester);
    expect(find.text('Bring back its answer'), findsOneWidget);
    // Nothing to check before an answer.
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Send it to a chatbot'), findsOneWidget);
  });

  testWidgets('Paste the answer reads it and goes on to check it', (
    tester,
  ) async {
    await _open(tester);
    await _next(tester);
    await _next(tester);

    await tester.tap(find.text('Paste the answer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing to paste yet'), findsOneWidget);

    _clipboard = 'Here it is:\n```json\n$timetableExample\n```';
    await tester.tap(find.text('Paste the answer'));
    await tester.pumpAndSettle();
    expect(find.text('Check it'), findsOneWidget);
    // The name is isolated, so a name ending in a letter or digit of the
    // other direction keeps the count after it ("חדו\"א I: 3 מפגשים").
    expect(find.text('${isolated('Calculus 1')}: 4 meetings'), findsOneWidget);
    expect(_canAdd(tester), isTrue);
  });

  testWidgets('an answer that cannot be read says what to ask', (tester) async {
    await _open(tester);
    await _next(tester);
    await _next(tester);
    await tester.enterText(_replyBox, 'Sorry, I can only describe it.');
    await tester.pump();
    expect(find.textContaining("can't be imported"), findsOneWidget);
    expect(find.textContaining('Write the whole file again'), findsOneWidget);
  });

  testWidgets('pasting the instructions back says where they go', (
    tester,
  ) async {
    await _open(tester);
    await _next(tester);
    await _next(tester);
    _clipboard = timetablePrompt;
    await tester.tap(find.text('Paste the answer'));
    await tester.pumpAndSettle();
    expect(find.text('Check it'), findsNothing);
    expect(
      find.textContaining("These are LecCheck's instructions"),
      findsOneWidget,
    );
    expect(find.textContaining('Write the whole file again'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNull,
    );
  });

  testWidgets("the chatbot's semester name can be changed, and stays", (
    tester,
  ) async {
    await _pump(tester, timetableExample);
    final name = find.widgetWithText(TextField, 'Semester name');
    expect(
      tester.widget<TextField>(name).controller!.text,
      'Semester A 2026/27',
    );
    await tester.enterText(name, 'Semester B');
    await tester.pump();

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    await _next(tester);
    expect(tester.widget<TextField>(name).controller!.text, 'Semester B');
    expect(_canAdd(tester), isTrue);

    await tester.enterText(name, '');
    await tester.pump();
    expect(find.text('Enter a semester name'), findsOneWidget);
    expect(_canAdd(tester), isFalse);
  });

  testWidgets('the missing semester name is typed into its own field', (
    tester,
  ) async {
    final reply = _reply((j) => (j['semester'] as Map).remove('name'));
    await _pump(tester, reply);
    final name = find.widgetWithText(TextField, 'Semester name');
    expect(name, findsOneWidget);
    expect(_canAdd(tester), isFalse);

    // The first letter fills the name: the field stays, and so does the
    // keyboard (it went back to the reply box, which got the next letters).
    await tester.enterText(name, 'S');
    await tester.pump();
    expect(name, findsOneWidget);
    tester.testTextInput.enterText('Semester B');
    await tester.pump();
    expect(tester.widget<TextField>(name).controller!.text, 'Semester B');
    expect(_canAdd(tester), isTrue);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_replyBox).controller!.text, reply);
  });

  testWidgets('a chosen day stays on screen', (tester) async {
    await _pump(tester, _reply((j) => _lecture(j).remove('day')));
    final day = find.widgetWithText(DropdownButtonFormField<int>, 'Day');
    expect(day, findsOneWidget);

    await tester.tap(day);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monday').last);
    await tester.pumpAndSettle();

    expect(day, findsOneWidget);
    expect(_canAdd(tester), isTrue);
  });

  group('the moving pictures', () {
    /// On to the next step, without waiting for the pictures to end.
    Future<void> onward(WidgetTester tester) async {
      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
    }

    testWidgets('play on every step, and stand still when asked to', (
      tester,
    ) async {
      await _open(tester, moving: true);
      for (var step = 0; step < 3; step++) {
        await tester.pump(const Duration(seconds: 9));
        expect(tester.hasRunningAnimations, isTrue, reason: 'step $step');
        if (step < 2) await onward(tester);
      }

      await tester.pumpWidget(const SizedBox());
      await _open(tester);
      for (var step = 0; step < 3; step++) {
        await tester.pump(const Duration(seconds: 1));
        expect(tester.hasRunningAnimations, isFalse, reason: 'step $step');
        if (step < 2) await onward(tester);
      }
    });

    for (final locale in ['en', 'he']) {
      testWidgets('the answer lands on the Paste button · $locale', (
        tester,
      ) async {
        await _open(tester, moving: true, locale: locale);
        await onward(tester);
        await onward(tester);
        final file = find.text('{ }');
        final paste = find.byIcon(LecIcons.paste);
        // Out beside the Copy button, then on the button's icon.
        await tester.pump(const Duration(milliseconds: 1500));
        expect(
          (tester.getCenter(file) -
                  tester.getCenter(find.byIcon(LecIcons.copy)))
              .distance,
          lessThan(70),
        );
        await tester.pump(const Duration(milliseconds: 1150));
        expect(
          (tester.getCenter(file) - tester.getCenter(paste)).distance,
          lessThan(3),
        );
        // It's only a picture: the button under it still works.
        _clipboard = timetableExample;
        await tester.tap(paste);
        await tester.pump();
        await tester.pump();
        expect(find.byType(MiniWeek), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
      });
    }

    testWidgets('fit a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, moving: true);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      // An overflow anywhere fails the test.
      for (var step = 0; step < 3; step++) {
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        if (step < 2) await onward(tester);
      }
      expect(find.text('Step 3 of 4'), findsOneWidget);
    });

    testWidgets('step 3 stands still once there is an answer', (tester) async {
      await _open(tester, moving: true);
      await onward(tester);
      await onward(tester);
      _clipboard = 'Sorry, I can only describe it.';
      await tester.tap(find.text('Paste the answer'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining("can't be imported"), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tap(find.byTooltip('Clear'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('the classes land in the week once', (tester) async {
      double shown() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.descendant(
                    of: find.byType(MiniWeek),
                    matching: find.text('Calc').last,
                  ),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;

      await _open(tester, moving: true);
      await onward(tester);
      await onward(tester);
      _clipboard = timetableExample;
      await tester.tap(find.text('Paste the answer'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Check it'), findsOneWidget);
      expect(shown(), 0);
      await tester.pump(MiniWeek.landingTime(4));
      await tester.pump();
      expect(shown(), 1);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(find.text('Back'));
      await tester.pump();
      await onward(tester);
      expect(find.text('Check it'), findsOneWidget);
      expect(shown(), 1);
    });
  });
}
