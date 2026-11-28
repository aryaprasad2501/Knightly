import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/database/app_database.dart';
import 'package:knightly/core/sync/sync_engine.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/features/insights/domain/weekly_review.dart';
import 'package:knightly/features/tasks/data/task_repository.dart';
import 'package:knightly/features/tasks/domain/recurrence.dart';
import 'package:knightly/features/tasks/domain/task.dart';
import 'package:knightly/features/today/data/day_review_repository.dart';

import '../../core/sync/fake_cloud.dart';
import '../../helpers/pump_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final evening = DateTime(2026, 11, 28, 20, 30); // Saturday
  final today = CalendarDate.of(evening);

  group('repository', () {
    late AppDatabase db;
    late DayReviewRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DayReviewRepository(db, clock: () => evening);
    });
    tearDown(() => db.close());

    test('one review per day; saving again replaces it', () async {
      await repo.save(today, rating: 3, note: ' fine ');
      await repo.save(today, rating: 5);
      final all = await repo.watchSince(today.addDays(-1)).first;
      expect(all, hasLength(1));
      expect((all.single.rating, all.single.note), (5, ''));
    });

    test('the id is fixed by the day and looks like any other id', () {
      final id = DayReviewRepository.uuidFor(today);
      expect(id, '00000000-0000-4000-8000-002026112800');
      expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(id),
        isTrue,
      );
    });

    test('an empty review or a bad rating is refused', () {
      expect(() => repo.save(today), throwsArgumentError);
      expect(() => repo.save(today, rating: 6), throwsArgumentError);
    });

    test('moving open missions to tomorrow keeps done ones where they are', () async {
      final tasks = TaskRepository(db, clock: () => evening);
      final open = await tasks.create(TaskDraft(title: 'Open', dueDate: today));
      final done = await tasks.create(TaskDraft(title: 'Done', dueDate: today));
      await tasks.complete(done);
      await tasks.moveTo([open, done], today.addDays(1));
      expect((await tasks.find(open))!.dueDate, today.addDays(1));
      expect((await tasks.find(done))!.dueDate, today);
    });
  });

  test('two phones reviewing the same day meet on one record when syncing', () async {
    final cloud = FakeCloud();
    final a = AppDatabase(NativeDatabase.memory()), b = AppDatabase(NativeDatabase.memory());
    addTearDown(a.close);
    addTearDown(b.close);
    await DayReviewRepository(a, clock: () => evening).save(today, rating: 2);
    await DayReviewRepository(b, clock: () => evening.add(const Duration(minutes: 5))).save(today, rating: 4);
    final ea = SyncEngine(a, cloud, deviceId: 'a'), eb = SyncEngine(b, cloud, deviceId: 'b');
    await ea.sync();
    await eb.sync();
    await ea.sync();
    expect(cloud.count('day_reviews'), 1);
    for (final db in [a, b]) {
      final r = (await DayReviewRepository(db).watchSince(today).first).single;
      expect(r.rating, 4, reason: 'the newer review wins');
    }
  });

  test('the weekly review averages the ratings and names the best day', () {
    final line = ratingsLine([(today, 5), (today.addDays(-1), 3), (today.addDays(-9), 1)], today)!;
    expect(line.text, 'You rated your days 4.0 out of 5 on average (2 reviews); the best was Saturday.');
    expect(ratingsLine([(today, 5)], today), isNull);
  });

  group('Home card', () {
    testWidgets('appears in the evening; moves open missions; saves a rating', (tester) async {
      usePhoneViewport(tester);
      final db = await pumpSeededKnightlyApp(
        tester,
        now: evening,
        seed: (db) async {
          final tasks = TaskRepository(db, clock: () => evening);
          await tasks.create(TaskDraft(title: 'Call the bank', dueDate: today));
          await tasks.create(TaskDraft(title: 'Stretch', dueDate: today, recurrence: DailyRecurrence()));
        },
      );
      await scrollTo(tester, find.text('How did today go?'));
      expect(find.text('2 missions still open'), findsOneWidget);
      expect(find.text('Repeating missions stay on their day.'), findsOneWidget);
      await tester.tap(find.text('Move to tomorrow').hitTestable());
      await settleWithDatabase(tester);
      final moved = await tester.runAsync(() => TaskRepository(db).watchOpen().first);
      expect(
        {for (final t in moved!) t.title: t.dueDate},
        {'Call the bank': today.addDays(1), 'Stretch': today},
      );

      await scrollTo(tester, find.text('4 · Good'));
      await tester.tap(find.text('4 · Good').hitTestable());
      await tester.pump();
      await scrollTo(tester, find.text('Save review'));
      await tester.tap(find.text('Save review').hitTestable());
      await settleWithDatabase(tester);
      await scrollToTop(tester);
      await scrollTo(tester, find.text('Today: Good (4/5)'));
      expect(find.text('Today: Good (4/5)'), findsOneWidget);
    });

    testWidgets('is not shown during the day', (tester) async {
      usePhoneViewport(tester);
      await pumpKnightlyApp(tester, now: DateTime(2026, 11, 28, 10));
      expect(find.text('How did today go?'), findsNothing);
    });
  });
}
