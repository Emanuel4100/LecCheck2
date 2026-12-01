import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/format.dart';
import 'package:leccheck/core/backup/timetable_import.dart';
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

Future<void> _pump(WidgetTester tester, String reply) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            FmtScope(fmt: Fmt('en', use24h: true), child: child!),
        home: const TimetableImportPage(),
      ),
    ),
  );
  await tester.enterText(_replyBox, reply);
  await tester.pump();
}

bool _canAdd(WidgetTester tester) =>
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Add semester'))
        .onPressed !=
    null;

void main() {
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

    expect(tester.widget<TextField>(_replyBox).controller!.text, reply);
    expect(tester.widget<TextField>(name).controller!.text, 'Semester B');
    expect(_canAdd(tester), isTrue);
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
}
