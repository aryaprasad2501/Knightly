import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/features/settings/data/support_channel.dart';
import 'package:knightly/features/settings/domain/bug_report.dart';
import 'package:knightly/features/settings/presentation/report_bug_sheet.dart';

import '../../helpers/pump_app.dart';

class FakeSupport extends SupportChannel {
  FakeSupport({this.hasMailApp = true});

  final bool hasMailApp;
  ({String to, String subject, String body})? sent;

  @override
  Future<DeviceDetails> deviceDetails() async =>
      const DeviceDetails(android: '15', sdk: 35, model: 'Google Pixel 8');

  @override
  Future<bool> email({required String to, required String subject, required String body}) async {
    if (!hasMailApp) return false;
    sent = (to: to, subject: subject, body: body);
    return true;
  }
}

void main() {
  test('the report has the person\'s words, then app and phone details, and no records', () {
    final (subject, body) = bugReport(
      description: 'Water widget shows 0 ml\nafter adding a glass',
      appVersion: '1.0.0 (7)',
      device: const DeviceDetails(android: '15', sdk: 35, model: 'Google Pixel 8'),
      theme: 'darkKnight',
      modulesOn: 9,
      signedIn: true,
    );
    expect(subject, 'Knightly bug: Water widget shows 0 ml');
    expect(body, startsWith('Water widget shows 0 ml\nafter adding a glass'));
    expect(body, contains('App: 1.0.0 (7)'));
    expect(body, contains('Phone: Google Pixel 8'));
    expect(body, contains('Android: 15 (API 35)'));
    expect(body, contains('Cloud sync: signed in'));
  });

  test('an empty description still makes a usable report; long first lines are cut', () {
    final (subject, body) = bugReport(
      description: '  ',
      appVersion: null,
      device: const DeviceDetails(),
      theme: 'shadowCat',
      modulesOn: 3,
      signedIn: false,
    );
    expect(subject, 'Knightly bug: report');
    expect(body, contains('App: unknown'));
    expect(
      bugReport(
        description: 'x' * 100,
        appVersion: null,
        device: const DeviceDetails(),
        theme: 't',
        modulesOn: 0,
        signedIn: false,
      ).$1.length,
      lessThan(80),
    );
  });

  testWidgets('without an address in the build, Report a bug says it is not set up', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester);
    await openSettings(tester);
    await scrollTo(tester, find.text('Report a bug'));
    expect(find.text('Not set up in this build'), findsOneWidget);
  });

  testWidgets('the sheet opens the mail app with the report, or says there is none', (tester) async {
    usePhoneViewport(tester);
    final support = FakeSupport();
    await pumpKnightlyApp(tester, overrides: [supportChannelProvider.overrideWithValue(support)]);
    unawaited(showReportBugSheet(tester.element(find.byType(Scaffold).first)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'The dock flickers');
    await tester.tap(find.text('Open mail app'));
    await settleWithDatabase(tester);
    expect(support.sent?.subject, 'Knightly bug: The dock flickers');
    expect(support.sent?.body, contains('Phone: Google Pixel 8'));
    expect(find.text('Open mail app'), findsNothing, reason: 'the sheet closed');
  });
}
