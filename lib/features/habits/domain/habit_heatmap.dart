import '../../../core/time/calendar_date.dart';
import '../../../core/time/habit_schedule.dart';
import 'habit.dart';

/// How one day looks in a habit's year view.
enum HeatDay {
  /// Checked in fully.
  done,

  /// Some check-ins, short of the daily target.
  partial,

  /// Expected and not done (a finished day).
  missed,

  /// Not expected (rest day, or a "times per week" habit's day off).
  rest,

  /// Before the habit started, after today, or today still open.
  none,
}

/// A grid of weeks (columns, Monday first) by weekdays (rows) ending this
/// week, for one habit or for all of them.
class HeatGrid {
  const HeatGrid({required this.firstMonday, required this.cells});

  final CalendarDate firstMonday;

  /// Column by column (week), Monday to Sunday: 0–1 how much was done, or
  /// null when nothing was expected that day. A missed day is 0.
  final List<double?> cells;

  int get weeks => cells.length ~/ 7;

  CalendarDate dayAt(int index) => firstMonday.addDays(index);
}

/// The best month in a year view: the one with the highest share done.
typedef BestMonth = ({int year, int month, double rate});

/// One habit's year: day by day, and the figures shown beside it.
class HabitYear {
  const HabitYear({
    required this.grid,
    required this.days,
    required this.done,
    required this.expected,
    this.best,
  });

  final HeatGrid grid;
  final List<HeatDay> days;

  /// Days done and days expected in the window (finished days only).
  final int done;
  final int expected;
  final BestMonth? best;

  double? get rate => expected == 0 ? null : done / expected;

  static HabitYear of(Habit habit, Map<CalendarDate, int> counts, CalendarDate today, {int weeks = 53}) {
    final firstMonday = weekStartOf(today).addDays(-7 * (weeks - 1));
    final days = <HeatDay>[];
    final cells = <double?>[];
    final byMonth = <(int, int), (int, int)>{}; // (year, month) -> (done, expected)
    var done = 0, expected = 0;
    final perWeek = habit.schedule is TimesPerWeek;
    for (var i = 0; i < weeks * 7; i++) {
      final d = firstMonday.addDays(i);
      final count = counts[d] ?? 0;
      final HeatDay day;
      if (d.isAfter(today) || d.isBefore(habit.startDate)) {
        day = HeatDay.none;
      } else if (count >= habit.target) {
        day = HeatDay.done;
      } else if (d == today) {
        day = count > 0 ? HeatDay.partial : HeatDay.none; // today isn't over
      } else if (perWeek || !habit.schedule.isScheduledOn(d)) {
        day = count > 0 ? HeatDay.partial : HeatDay.rest;
      } else {
        day = count > 0 ? HeatDay.partial : HeatDay.missed;
      }
      days.add(day);
      cells.add(switch (day) {
        HeatDay.done => 1.0,
        HeatDay.partial => (count / habit.target).clamp(0.2, 0.8),
        HeatDay.missed => 0.0,
        HeatDay.rest || HeatDay.none => null,
      });
      // Counted days: done ones, and expected ones that are over.
      final counted = day == HeatDay.done || day == HeatDay.missed || (day == HeatDay.partial && !perWeek);
      if (counted) {
        expected++;
        if (day == HeatDay.done) done++;
        final key = (d.year, d.month);
        final (md, me) = byMonth[key] ?? (0, 0);
        byMonth[key] = (md + (day == HeatDay.done ? 1 : 0), me + 1);
      }
    }
    BestMonth? best;
    for (final MapEntry(key: (y, m), value: (md, me)) in byMonth.entries) {
      if (me < 7) continue; // too few days to call it a month
      final rate = md / me;
      if (best == null || rate > best.rate) best = (year: y, month: m, rate: rate);
    }
    return HabitYear(
      grid: HeatGrid(firstMonday: firstMonday, cells: cells),
      days: days,
      done: done,
      expected: expected,
      best: best,
    );
  }
}

/// All habits together: each day's share of the day's expected habits that
/// were done (habits with fixed days only).
HeatGrid allHabitsGrid(
  List<Habit> habits,
  Map<(int, CalendarDate), int> counts,
  CalendarDate today, {
  int weeks = 53,
}) {
  final firstMonday = weekStartOf(today).addDays(-7 * (weeks - 1));
  final cells = <double?>[];
  for (var i = 0; i < weeks * 7; i++) {
    final d = firstMonday.addDays(i);
    if (d.isAfter(today)) {
      cells.add(null);
      continue;
    }
    var expected = 0, done = 0;
    for (final h in habits) {
      if (d.isBefore(h.startDate) || h.schedule is TimesPerWeek || !h.schedule.isScheduledOn(d)) continue;
      final c = counts[(h.id, d)] ?? 0;
      if (d == today && c < h.target) continue; // today isn't over
      expected++;
      if (c >= h.target) done++;
    }
    cells.add(expected == 0 ? null : done / expected);
  }
  return HeatGrid(firstMonday: firstMonday, cells: cells);
}

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];
