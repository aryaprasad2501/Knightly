import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/app/home_widget_sync.dart';
import 'package:knightly/app/knightly_root.dart';
import 'package:knightly/core/database/app_database.dart';
import 'package:knightly/core/database/database_provider.dart';
import 'package:knightly/core/design/ambient/k_ambient_scene.dart';
import 'package:knightly/core/design/components/k_navigation_bar.dart';
import 'package:knightly/core/design/brand/k_boot_sequence.dart';
import 'package:knightly/core/design/motion/k_device_tilt.dart';
import 'package:knightly/features/settings/application/display_controllers.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/core/time/clock.dart';
import 'package:knightly/features/account/application/account_providers.dart';
import 'package:knightly/features/account/application/sync_controller.dart';
import 'package:knightly/features/demo/application/demo_mode.dart';
import 'package:knightly/features/demo/data/demo_seed.dart';
import 'package:knightly/features/settings/presentation/welcome_sheet.dart';
import 'package:knightly/features/sleep/data/sleep_detection_channel.dart';
import 'package:knightly/features/tasks/data/task_repository.dart';
import 'package:knightly/features/tasks/domain/task.dart';

import '../../core/sync/fake_cloud.dart';
import '../../helpers/fake_account.dart';
import '../../helpers/fake_sleep_detector.dart';
import '../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);

  test('the sample data fills every main module', () async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    addTearDown(db.close);
    await seedDemo(db, now: now);
    final tasks = await db.select(db.tasks).get();
    expect(tasks.length, greaterThanOrEqualTo(6));
    expect(await db.select(db.habits).get(), hasLength(3));
    expect((await db.select(db.habitCheckIns).get()).length, greaterThan(40));
    expect(await db.select(db.waterLogs).get(), isNotEmpty);
    expect(await db.select(db.sleepLogs).get(), hasLength(11));
    expect(await db.select(db.events).get(), hasLength(3));
    expect(await db.select(db.wishItems).get(), hasLength(3));
  });

  testWidgets('demo opens on samples, never touches real data, and leaving brings it back', (tester) async {
    usePhoneViewport(tester);
    final real = testDatabase();
    await tester.runAsync(
      () => TaskRepository(
        real,
        clock: () => now,
      ).create(TaskDraft(title: 'My real mission', dueDate: CalendarDate.of(now))),
    );

    ProviderContainer build({AppDatabase? demo, required List<Override> extra}) => ProviderContainer(
      overrides: [
        if (demo == null) ...[
          appDatabaseProvider.overrideWithValue(real),
          accountServiceProvider.overrideWithValue(FakeAccountService()),
          autoSyncEnabledProvider.overrideWithValue(false),
          homeWidgetEnabledProvider.overrideWithValue(false),
          sleepDetectorProvider.overrideWithValue(FakeSleepDetector()),
        ] else
          ...demoOverrides(demo),
        liveSceneEnabledProvider.overrideWithValue(false),
        deviceTiltEnabledProvider.overrideWithValue(false),
        soundsAllowedProvider.overrideWithValue(false),
        cloudStoreFactoryProvider.overrideWithValue((_) => FakeCloud()),
        clockProvider.overrideWithValue(() => now),
        ...extra,
      ],
    );

    final relay = DemoRelay();
    final first = build(
      extra: [
        demoSwitchProvider.overrideWithValue(relay),
        bootSequenceEnabledProvider.overrideWithValue(false),
        welcomeEnabledProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpWidget(KnightlyRoot(build: build, relay: relay, initial: first));
    await settleWithDatabase(tester);

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
        await settleWithDatabase(tester);
      }
      expect(finder, findsWidgets);
    }

    Future<void> openTasks() async {
      await tester.tap(find.descendant(of: find.byType(KNavigationBar), matching: find.text('Tasks')));
      await settleWithDatabase(tester);
    }

    await openSettings(tester);
    await scrollTo(tester, find.text('Help'));
    await tester.tap(find.text('Help').hitTestable());
    await settleWithDatabase(tester);
    await scrollTo(tester, find.text('Try with sample data'));
    await tester.tap(find.text('Try with sample data'));
    await waitFor(find.text('DEMO · sample data, not saved'));
    // A brand-new app on the samples.
    await openTasks();
    await waitFor(find.text('Plan the week'));
    expect(find.text('My real mission'), findsNothing);

    // Nothing reached the real database.
    final realTasks = await tester.runAsync(() => real.select(real.tasks).get());
    expect(realTasks!.map((t) => t.title), ['My real mission']);

    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave demo'));
    for (var i = 0; i < 20; i++) {
      await settleWithDatabase(tester);
    }
    expect(find.text('DEMO · sample data, not saved'), findsNothing);
    await openTasks();
    await waitFor(find.text('My real mission'));
    expect(find.text('Plan the week'), findsNothing);
  });
}
