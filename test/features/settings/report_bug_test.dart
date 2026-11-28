import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/features/account/application/account_providers.dart';
import 'package:knightly/features/account/data/bug_reporter.dart';
import 'package:knightly/features/settings/data/support_channel.dart';
import 'package:knightly/features/settings/domain/bug_report.dart';
import 'package:knightly/features/settings/presentation/report_bug_sheet.dart';

import '../../helpers/fake_account.dart';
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

  testWidgets('signed out and no address in the build: it says to sign in', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester);
    await openSettings(tester);
    await scrollTo(tester, find.text('Report a bug'));
    expect(find.text('Sign in with Google (top of Settings) to send reports from here'), findsOneWidget);
  });

  testWidgets('the sheet opens the mail app with the report, or says there is none', (tester) async {
    usePhoneViewport(tester);
    final support = FakeSupport();
    await pumpKnightlyApp(tester, overrides: [supportChannelProvider.overrideWithValue(support)]);
    unawaited(showReportBugSheet(tester.element(find.byType(Scaffold).first), signedIn: false));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'The dock flickers');
    await tester.tap(find.text('Open mail app'));
    await settleWithDatabase(tester);
    expect(support.sent?.subject, 'Knightly bug: The dock flickers');
    expect(support.sent?.body, contains('Phone: Google Pixel 8'));
    expect(find.text('Open mail app'), findsNothing, reason: 'the sheet closed');
  });

  testWidgets('signed in: the report is sent from inside the app, with the account', (tester) async {
    usePhoneViewport(tester);
    final reporter = FakeReporter();
    await pumpKnightlyApp(
      tester,
      account: FakeAccountService(user: FakeAccountService.sample),
      overrides: [
        bugReporterProvider.overrideWithValue(reporter),
        supportChannelProvider.overrideWithValue(FakeSupport()),
      ],
    );
    await openSettings(tester);
    await scrollTo(tester, find.text('Report a bug'));
    await tester.tap(find.text('Report a bug').hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Calendar skips a day');
    await tester.tap(find.text('Send report'));
    await settleWithDatabase(tester);
    expect(reporter.sent?.uid, FakeAccountService.sample.uid);
    expect(reporter.sent?.subject, 'Knightly bug: Calendar skips a day');
    expect(find.text('Report sent. Thank you!'), findsOneWidget);
  });

  testWidgets('signed in but offline: says so and keeps the text', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(
      tester,
      account: FakeAccountService(user: FakeAccountService.sample),
      overrides: [
        bugReporterProvider.overrideWithValue(FakeReporter(fail: true)),
        supportChannelProvider.overrideWithValue(FakeSupport()),
      ],
    );
    unawaited(showReportBugSheet(tester.element(find.byType(Scaffold).first), signedIn: true));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Offline report');
    await tester.tap(find.text('Send report'));
    await settleWithDatabase(tester);
    expect(find.textContaining("couldn't be sent"), findsOneWidget);
    expect(find.text('Offline report'), findsOneWidget);
  });
}

class FakeReporter implements BugReporter {
  FakeReporter({this.fail = false});

  final bool fail;
  ({String uid, String subject})? sent;

  @override
  Future<void> send({
    required String uid,
    required String email,
    required String subject,
    required String body,
  }) async {
    if (fail) throw Exception('offline');
    sent = (uid: uid, subject: subject);
  }
}
