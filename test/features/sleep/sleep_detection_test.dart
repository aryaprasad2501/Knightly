import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:knightly/app/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/database/database_provider.dart';
import 'package:knightly/core/design/components/k_navigation_bar.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/core/time/clock.dart';
import 'package:knightly/features/sleep/application/sleep_detection_controller.dart';
import 'package:knightly/features/sleep/data/sleep_detection_channel.dart';
import 'package:knightly/features/sleep/data/sleep_repository.dart';
import 'package:knightly/features/sleep/domain/sleep.dart';
import 'package:knightly/features/sleep/domain/sleep_detection.dart';
import 'package:knightly/features/sleep/presentation/sleep_details_screen.dart';

import '../../helpers/fake_sleep_detector.dart';
import '../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);
  final today = CalendarDate.of(now);

  SleepSegment seg(DateTime start, DateTime end, {int status = SleepSegment.successful}) =>
      SleepSegment(start: start, end: end, status: status);

  group('nights from segments', () {
    test('segments ending the same morning join; failed ones and naps are left out', () {
      final nights = nightsFromSegments([
        seg(DateTime(2026, 11, 28, 23, 10), DateTime(2026, 11, 29, 3)),
        seg(DateTime(2026, 11, 29, 3, 20), DateTime(2026, 11, 29, 7, 15)),
        seg(DateTime(2026, 11, 29, 14), DateTime(2026, 11, 29, 14, 40)), // a nap, same day
        seg(DateTime(2026, 11, 27, 23), DateTime(2026, 11, 28, 7), status: 2), // not detected
      ]);
      expect(nights, hasLength(1));
      expect(nights.single.date, today);
      expect(nights.single.bedAt, DateTime(2026, 11, 28, 23, 10));
      expect(nights.single.wakeAt, DateTime(2026, 11, 29, 7, 15), reason: 'the afternoon nap stays apart');
    });

    test('too short or too long is not a night', () {
      expect(nightsFromSegments([seg(DateTime(2026, 11, 29, 6), DateTime(2026, 11, 29, 7))]), isEmpty);
      expect(nightsFromSegments([seg(DateTime(2026, 11, 27, 6), DateTime(2026, 11, 28, 7))]), isEmpty);
    });
  });

  test('importing adds detected nights and never replaces one you entered', () async {
    final db = testDatabase();
    addTearDown(db.close);
    final detector = FakeSleepDetector(
      segments: [
        seg(DateTime(2026, 11, 27, 23), DateTime(2026, 11, 28, 7)),
        seg(DateTime(2026, 11, 28, 22, 30), DateTime(2026, 11, 29, 6, 30)),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        sleepDetectorProvider.overrideWithValue(detector),
      ],
    );
    addTearDown(container.dispose);
    // You logged this morning yourself.
    await SleepRepository(
      db,
      clock: () => now,
    ).save(SleepDraft(date: today, bedtime: const ClockTime(0, 0), wakeTime: const ClockTime(8, 0)));

    expect(await container.read(sleepDetectionProvider.notifier).importDetected(), 1);
    final nights = await SleepRepository(db).watchNights(since: today.addDays(-3)).first;
    final byDate = {for (final n in nights) n.date: n};
    expect(byDate[today]!.wakeTime, DateTime(2026, 11, 29, 8), reason: 'yours kept');
    expect(byDate[today.addDays(-1)]!.bedtime, DateTime(2026, 11, 27, 23));
    expect(
      await container.read(sleepDetectionProvider.notifier).importDetected(),
      0,
      reason: 'handed over once',
    );
  });

  group('Sleep page switch', () {
    testWidgets('turning it on asks Android and shows it is on', (tester) async {
      usePhoneViewport(tester);
      final detector = FakeSleepDetector();
      await pumpKnightlyApp(tester, now: now, sleep: detector);
      await pushSleepDetails(tester);
      expect(find.textContaining('Let your phone notice when you sleep'), findsOneWidget);
      await tester.tap(find.text('Detect sleep automatically'));
      await settleWithDatabase(tester);
      expect(detector.enabled, isTrue);
      expect(find.textContaining('On. Your phone notices'), findsOneWidget);
    });

    testWidgets('without the permission it says what is needed', (tester) async {
      usePhoneViewport(tester);
      await pumpKnightlyApp(
        tester,
        now: now,
        sleep: FakeSleepDetector(startProblem: 'permission'),
      );
      await pushSleepDetails(tester);
      await tester.tap(find.text('Detect sleep automatically'));
      await settleWithDatabase(tester);
      expect(find.textContaining('"Physical activity" permission'), findsOneWidget);
    });
  });
}

/// Opens Sleep's details page.
Future<void> pushSleepDetails(WidgetTester tester) async {
  unawaited(GoRouter.of(tester.element(find.byType(KNavigationBar))).push(AppRoutes.sleepDetails));
  await settleWithDatabase(tester);
  expect(find.byType(SleepDetailsScreen), findsOneWidget);
}
