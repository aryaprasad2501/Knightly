import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/modules/app_module.dart';
import '../../calendar/application/calendar_providers.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../habits/application/habits_providers.dart';
import '../../habits/domain/habit.dart';
import '../../home_care/application/home_care_providers.dart';
import '../../home_care/domain/care.dart';
import '../../nutrition/application/nutrition_providers.dart';
import '../../nutrition/domain/nutrition.dart';
import '../../routines/application/routines_providers.dart';
import '../../routines/domain/routine.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/task.dart';
import '../../workouts/application/workouts_providers.dart';
import '../../workouts/domain/workout_template.dart';
import '../../wishlist/application/wishlist_providers.dart';
import '../../wishlist/domain/wishlist.dart';
import '../domain/search.dart';

/// Everything search can find, from the modules that are on. Each module's
/// own providers stay the source of truth; nothing is copied or stored.
final searchablesProvider = Provider<List<Searchable>>((ref) {
  final on = ref.watch(enabledModulesProvider);
  final items = <Searchable>[];

  if (on.contains(AppModule.missions)) {
    final open = ref.watch(openTasksProvider).value ?? const <Task>[];
    final done = ref.watch(allCompletedTasksProvider).value ?? const <Task>[];
    final checks = ref.watch(taskChecksProvider).value ?? const <int, List<TaskCheck>>{};
    final projects = {for (final p in ref.watch(projectsProvider).value ?? const <Project>[]) p.id: p.name};
    for (final t in [...open, ...done]) {
      items.add(
        Searchable(
          kind: SearchKind.mission,
          title: t.title,
          detail: [if (t.isDone) 'Done', if (projects[t.projectId] case final p?) p].join(' · '),
          extra: [
            if (t.notes.isNotEmpty) t.notes,
            for (final c in checks[t.id] ?? const <TaskCheck>[]) c.title,
          ],
          source: t,
        ),
      );
    }
  }
  if (on.contains(AppModule.habits)) {
    final notes = <int, List<String>>{};
    for (final c in ref.watch(habitCheckInsProvider).value ?? const <HabitCheckIn>[]) {
      if (c.note case final n?) (notes[c.habitId] ??= []).add(n);
    }
    for (final h in ref.watch(activeHabitsProvider).value ?? const <Habit>[]) {
      items.add(
        Searchable(
          kind: SearchKind.habit,
          title: h.name,
          detail: h.schedule.describe(),
          extra: notes[h.id] ?? const [],
          source: h,
        ),
      );
    }
  }
  if (on.contains(AppModule.calendar)) {
    for (final e in ref.watch(eventsProvider).value ?? const <CalendarEvent>[]) {
      items.add(
        Searchable(
          kind: SearchKind.event,
          title: e.title,
          detail: e.recurrence?.describe() ?? e.startDate.toStorage(),
          extra: [if (e.notes.isNotEmpty) e.notes],
          source: e,
        ),
      );
    }
  }
  if (on.contains(AppModule.routines)) {
    for (final r in ref.watch(routinesProvider).value ?? const <Routine>[]) {
      items.add(
        Searchable(
          kind: SearchKind.routine,
          title: r.name,
          detail: '${r.steps.length} steps',
          extra: [for (final s in r.steps) s.title],
          source: r,
        ),
      );
    }
  }
  if (on.contains(AppModule.homeCare)) {
    for (final s in ref.watch(careJobStatesProvider).value ?? const <CareJobState>[]) {
      final job = s.job;
      items.add(
        Searchable(
          kind: SearchKind.careJob,
          title: job.title,
          detail: job.areaLabel,
          extra: [if (job.notes case final n? when n.isNotEmpty) n],
          source: job,
        ),
      );
    }
  }
  if (on.contains(AppModule.nutrition)) {
    for (final f in ref.watch(foodsProvider).value ?? const <Food>[]) {
      items.add(Searchable(kind: SearchKind.food, title: f.name, detail: f.serving, source: f));
    }
  }
  if (on.contains(AppModule.workouts)) {
    for (final t in ref.watch(workoutTemplatesProvider).value ?? const <WorkoutTemplate>[]) {
      items.add(
        Searchable(
          kind: SearchKind.workoutTemplate,
          title: t.name,
          detail: t.summary,
          extra: [for (final e in t.exercises) e.name],
          source: t,
        ),
      );
    }
  }
  if (on.contains(AppModule.wishlist)) {
    final cats = {
      for (final c in ref.watch(wishCategoriesProvider).value ?? const <WishCategory>[]) c.id: c.name,
    };
    for (final w in ref.watch(wishItemsProvider).value ?? const <WishItem>[]) {
      items.add(
        Searchable(
          kind: SearchKind.wish,
          title: w.name,
          detail: [w.status.label, if (cats[w.categoryId] case final c?) c].join(' · '),
          extra: [if (w.notes.isNotEmpty) w.notes],
          source: w,
        ),
      );
    }
  }
  return items;
});

/// The query typed on the search screen.
class SearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

final searchQueryProvider = NotifierProvider<SearchQuery, String>(SearchQuery.new);

/// Results for the current query, grouped by module.
final searchResultsProvider = Provider<Map<SearchKind, List<SearchHit>>>(
  (ref) => searchAll(ref.watch(searchQueryProvider), ref.watch(searchablesProvider)),
);
