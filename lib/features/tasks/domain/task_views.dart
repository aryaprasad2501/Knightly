import '../../../core/time/calendar_date.dart';
import 'due_format.dart';
import 'task.dart';

/// The lenses on the mission list.
enum TaskView {
  today('Today'),
  upcoming('Upcoming'),
  anytime('Anytime'),
  done('Done');

  const TaskView(this.label);

  final String label;
}

/// A titled group of missions in a list.
class TaskSection {
  const TaskSection(this.title, this.tasks, {this.emphasis = false, this.reorderable = false});

  final String title;
  final List<Task> tasks;

  /// Draw attention (used for "Overdue").
  final bool emphasis;

  /// Missions here share one day, so they can be dragged into order.
  final bool reorderable;
}

const _unordered = 1 << 30;

/// Orders open missions the way a person scans a day: dated before undated,
/// earlier dates first, timed before untimed, then higher priority, then oldest.
int compareOpenTasks(Task a, Task b) {
  int byNullLast<T extends Comparable<T>>(T? x, T? y) {
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return x.compareTo(y);
  }

  return [
    byNullLast(a.dueDate, b.dueDate),
    // Within a day, the person's own order (from dragging) comes first.
    (a.sortOrder ?? _unordered).compareTo(b.sortOrder ?? _unordered),
    byNullLast(a.dueTime, b.dueTime),
    b.priority.storageValue.compareTo(a.priority.storageValue),
    a.createdAt.compareTo(b.createdAt),
    a.id.compareTo(b.id),
  ].firstWhere((c) => c != 0, orElse: () => 0);
}

/// Missions shown under [view]. [open] are incomplete missions, [done] are
/// completed ones (newest first). [projectId] filters when non-null.
List<TaskSection> sectionsFor(
  TaskView view, {
  required List<Task> open,
  required List<Task> done,
  required CalendarDate today,
  int? projectId,
}) {
  bool inProject(Task t) => projectId == null || t.projectId == projectId;
  final tasks = open.where(inProject).toList()..sort(compareOpenTasks);

  switch (view) {
    case TaskView.today:
      final overdue = tasks.where((t) => t.isOverdue(today)).toList();
      final dueToday = tasks.where((t) => t.isDueOn(today)).toList();
      return [
        if (overdue.isNotEmpty) TaskSection('Overdue', overdue, emphasis: true),
        if (dueToday.isNotEmpty) TaskSection('Today', dueToday, reorderable: true),
      ];
    case TaskView.upcoming:
      final byDate = <CalendarDate, List<Task>>{};
      for (final t in tasks.where((t) => t.dueDate != null && t.dueDate!.isAfter(today))) {
        byDate.putIfAbsent(t.dueDate!, () => []).add(t);
      }
      return [
        for (final MapEntry(:key, :value) in byDate.entries)
          TaskSection(describeDay(key, today), value, reorderable: true),
      ];
    case TaskView.anytime:
      final undated = tasks.where((t) => t.dueDate == null).toList();
      return [if (undated.isNotEmpty) TaskSection('No date', undated, reorderable: true)];
    case TaskView.done:
      final finished = done.where(inProject).toList()
        ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
      final todayDone = finished.where((t) => CalendarDate.of(t.completedAt!) == today).toList();
      final earlier = finished.where((t) => CalendarDate.of(t.completedAt!) != today).toList();
      return [
        if (todayDone.isNotEmpty) TaskSection('Completed today', todayDone),
        if (earlier.isNotEmpty) TaskSection('Earlier', earlier),
      ];
  }
}

/// How many missions each view would show (for the view chips).
int countFor(
  TaskView view, {
  required List<Task> open,
  required List<Task> done,
  required CalendarDate today,
  int? projectId,
}) => sectionsFor(
  view,
  open: open,
  done: done,
  today: today,
  projectId: projectId,
).fold(0, (sum, s) => sum + s.tasks.length);

/// Whether [t] was one of [today]'s commitments: dated today or earlier.
bool _committedFor(Task t, CalendarDate today) => t.dueDate != null && !t.dueDate!.isAfter(today);

/// Today's mission figures for the Home command center.
class MissionSummary {
  const MissionSummary({required this.openToday, required this.completedToday, required this.next});

  /// Open missions due today or overdue.
  final int openToday;

  /// Today's commitments (due today or overdue) that were completed today.
  /// Finishing a future mission early does not count here — it would inflate
  /// today's share and count again on its own day — nor does an undated one,
  /// which was never part of today's total.
  final int completedToday;

  /// The mission to do next, if any open mission exists.
  final Task? next;

  int get totalToday => openToday + completedToday;

  /// Share of today's missions completed, or null when there were none.
  double? get completion => totalToday == 0 ? null : completedToday / totalToday;

  static MissionSummary compute({
    required List<Task> open,
    required List<Task> done,
    required CalendarDate today,
  }) {
    final sorted = [...open]..sort(compareOpenTasks);
    return MissionSummary(
      openToday: sorted.where((t) => t.isActionableOn(today)).length,
      completedToday: done
          .where((t) => _committedFor(t, today) && CalendarDate.of(t.completedAt!) == today)
          .length,
      // Dated missions sort first, so this is the most urgent; otherwise the top undated one.
      next: sorted.isEmpty ? null : sorted.first,
    );
  }
}

/// Missions matching [query] (case-insensitive, every word must appear in the
/// title, notes, checklist or project name): open ones first in list order,
/// then completed ones newest first. Empty for a blank query.
List<TaskSection> searchTasks(
  String query, {
  required List<Task> open,
  required List<Task> done,
  Map<int, List<TaskCheck>> checks = const {},
  String? Function(int? projectId)? projectName,
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return const [];
  bool matches(Task t) {
    final haystack = [
      t.title,
      t.notes,
      for (final c in checks[t.id] ?? const <TaskCheck>[]) c.title,
      projectName?.call(t.projectId) ?? '',
    ].join('\n').toLowerCase();
    return words.every(haystack.contains);
  }

  final openHits = open.where(matches).toList()..sort(compareOpenTasks);
  final doneHits = done.where(matches).toList();
  return [
    if (openHits.isNotEmpty) TaskSection('Open', openHits),
    if (doneHits.isNotEmpty) TaskSection('Done', doneHits),
  ];
}
