import '../../../core/database/app_database.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/habit_schedule.dart';
import '../../../core/time/recurrence.dart';
import '../../calendar/data/event_repository.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../habits/data/habit_repository.dart';
import '../../habits/domain/habit.dart';
import '../../settings/data/settings_repository.dart';
import '../../sleep/data/sleep_repository.dart';
import '../../sleep/domain/sleep.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/domain/task.dart';
import '../../water/data/water_repository.dart';
import '../../wishlist/data/wishlist_repository.dart';
import '../../wishlist/domain/wishlist.dart';

/// Fills a fresh, temporary database with clearly fictional sample data for
/// Demo mode. Never called on the real database. Deterministic (no random),
/// so every demo looks the same and tests can rely on it.
Future<void> seedDemo(AppDatabase db, {required DateTime now, String? themeStorageValue}) async {
  final today = CalendarDate.of(now);
  if (themeStorageValue != null) await SettingsRepository(db).write('appearance.theme', themeStorageValue);
  // The tour was seen on the real side; the demo should not show it again.
  await SettingsRepository(db).write('onboarding.welcome_seen', 'yes');

  // Missions: a few for today, one late, some ahead, some done.
  final tasks = TaskRepository(db, clock: () => now);
  await tasks.create(TaskDraft(title: 'Plan the week', priority: TaskPriority.high, dueDate: today));
  await tasks.create(TaskDraft(title: 'Call the dentist', dueDate: today, dueTime: const ClockTime(11, 0)));
  await tasks.create(TaskDraft(title: 'Water the plants', dueDate: today, recurrence: DailyRecurrence(3)));
  await tasks.create(TaskDraft(title: 'Return the library book', dueDate: today.addDays(-1)));
  await tasks.create(TaskDraft(title: 'Pay the electricity bill', dueDate: today.addDays(2)));
  await tasks.create(
    TaskDraft(title: 'Weekly review', dueDate: today.addDays(4), recurrence: WeeklyRecurrence({7})),
  );
  for (final title in ['Book train tickets', 'Clean the desk']) {
    final id = await tasks.create(TaskDraft(title: title, dueDate: today));
    await tasks.complete(id);
  }

  // Habits with a month of check-ins in a believable pattern.
  final habits = HabitRepository(db, clock: () => now);
  final read = await habits.create(const HabitDraft(name: 'Read 20 pages', schedule: EveryDay()));
  final walk = await habits.create(HabitDraft(name: 'Evening walk', schedule: TimesPerWeek(4)));
  final noPhone = await habits.create(
    const HabitDraft(name: 'No phone in bed', schedule: EveryDay(), kind: HabitKind.quit),
  );
  for (var back = 30; back >= 1; back--) {
    final day = today.addDays(-back);
    if (back % 5 != 0) await habits.setCount(read, day, 1);
    if (back % 2 == 0) await habits.setCount(walk, day, 1);
    if (back % 4 != 1) await habits.setCount(noPhone, day, 1);
  }
  await habits.setCount(read, today, 1);

  // Water for the past week and today.
  final water = WaterRepository(db, clock: () => now);
  for (var back = 7; back >= 0; back--) {
    final day = today.addDays(-back);
    // Most past days reach the 2 L goal; a couple fall short.
    for (var i = 0; i < (back == 0 ? 3 : (back % 3 == 0 ? 6 : 8 + back % 2)); i++) {
      await water.addOn(day, 250);
    }
  }

  // Ten nights of sleep.
  final sleep = SleepRepository(db, clock: () => now);
  for (var back = 10; back >= 0; back--) {
    await sleep.save(
      SleepDraft(
        date: today.addDays(-back),
        bedtime: ClockTime(back % 3 == 0 ? 0 : 23, (back * 7) % 60),
        wakeTime: ClockTime(7, (back * 11) % 45),
      ),
    );
  }

  // Calendar.
  final events = EventRepository(db, clock: () => now);
  await events.create(
    EventDraft(
      title: 'Team stand-up',
      startDate: today,
      startTime: const ClockTime(9, 30),
      durationMinutes: 15,
    ),
  );
  await events.create(
    EventDraft(
      title: 'Yoga class',
      startDate: today.addDays(1),
      startTime: const ClockTime(18, 0),
      durationMinutes: 60,
      recurrence: WeeklyRecurrence({today.addDays(1).weekday}),
    ),
  );
  await events.create(EventDraft(title: 'A friend\'s birthday', startDate: today.addDays(6)));

  // Wishlist.
  final wishes = WishlistRepository(db, clock: () => now);
  final home = await wishes.createCategory('Home');
  await wishes.create(WishItemDraft(name: 'Desk lamp', categoryId: home, priceMinor: 249900));
  await wishes.create(
    const WishItemDraft(name: 'Running shoes', priceMinor: 459900, status: WishStatus.planned),
  );
  final bought = await wishes.create(
    WishItemDraft(name: 'Notebook set', categoryId: home, priceMinor: 39900),
  );
  await wishes.setStatus(bought, WishStatus.bought);
}
