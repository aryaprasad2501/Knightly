import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/core/time/habit_schedule.dart';
import 'package:knightly/features/habits/domain/habit.dart';
import 'package:knightly/features/habits/domain/habit_heatmap.dart';

void main() {
  final today = CalendarDate(2026, 11, 29); // Sunday
  Habit habit({HabitSchedule schedule = const EveryDay(), int target = 1, CalendarDate? start}) => Habit(
    id: 1,
    name: 'Read',
    schedule: schedule,
    target: target,
    startDate: start ?? today.addDays(-9),
    createdAt: DateTime(2026, 11, 1),
  );

  HeatDay dayOf(HabitYear y, CalendarDate d) => y.days[y.grid.firstMonday.daysUntil(d)];

  test('done, part-done, missed, rest and not-yet days', () {
    final h = habit(schedule: SpecificDays({1, 3, 5}), target: 2, start: today.addDays(-13));
    final counts = {
      today.addDays(-6): 2, // Monday: done
      today.addDays(-4): 1, // Wednesday: part
      today.addDays(-3): 0, // Thursday: rest day
    };
    final y = HabitYear.of(h, counts, today);
    expect(y.grid.weeks, 53);
    expect(y.grid.firstMonday.weekday, 1);
    expect(dayOf(y, today.addDays(-6)), HeatDay.done);
    expect(dayOf(y, today.addDays(-4)), HeatDay.partial);
    expect(dayOf(y, today.addDays(-2)), HeatDay.missed, reason: 'Friday was expected');
    expect(dayOf(y, today.addDays(-3)), HeatDay.rest);
    expect(dayOf(y, today.addDays(-20)), HeatDay.none, reason: 'before it started');
    expect(y.grid.cells.last, isNull, reason: 'today (Sunday, a rest day)');
  });

  test('today counts once done, not before', () {
    final y1 = HabitYear.of(habit(), {}, today);
    expect(dayOf(y1, today), HeatDay.none);
    final y2 = HabitYear.of(habit(), {today: 1}, today);
    expect(dayOf(y2, today), HeatDay.done);
    expect((y2.done, y2.expected), (1, 10));
  });

  test('best month needs at least a week of expected days', () {
    final h = habit(start: CalendarDate(2026, 10, 1));
    final counts = {for (var d = CalendarDate(2026, 10, 1); d.month == 10; d = d.addDays(1)) d: 1};
    final y = HabitYear.of(h, counts, today);
    expect(y.best, (year: 2026, month: 10, rate: 1.0));
    final fresh = HabitYear.of(habit(start: today.addDays(-3)), {}, today);
    expect(fresh.best, isNull);
  });

  test('the all-habits grid is the share of each day\'s habits that were done', () {
    final a = habit();
    final b = Habit(
      id: 2,
      name: 'Walk',
      schedule: const EveryDay(),
      startDate: today.addDays(-9),
      createdAt: DateTime(2026, 11, 1),
    );
    final grid = allHabitsGrid([a, b], {(1, today.addDays(-1)): 1}, today);
    final yesterday = grid.cells[grid.firstMonday.daysUntil(today.addDays(-1))];
    expect(yesterday, 0.5);
    expect(grid.cells[grid.firstMonday.daysUntil(today.addDays(-30))], isNull);
  });
}
