import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../calendar/application/calendar_providers.dart';
import '../../habits/application/habits_providers.dart';
import '../../home_care/application/home_care_providers.dart';
import '../../nutrition/application/nutrition_providers.dart';
import '../../nutrition/domain/nutrition.dart' show formatKcal;
import '../../routines/application/routines_providers.dart';
import '../../workouts/application/workouts_providers.dart';
import '../../workouts/domain/workout.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../wishlist/application/wishlist_providers.dart';
import '../domain/bin_item.dart';
import '../../settings/application/units_controller.dart';

/// Everything in the Recycle Bin — missions, projects, habits, events,
/// routines, workouts, foods and Home care jobs — newest
/// deletion first. Built only from the other features' public application
/// providers (ARCHITECTURE.md › Layer rules).
final binItemsProvider = Provider<AsyncValue<List<BinItem>>>((ref) {
  final tasks = ref.watch(trashedTasksProvider);
  final projects = ref.watch(trashedProjectsProvider);
  final habits = ref.watch(trashedHabitsProvider);
  final events = ref.watch(trashedEventsProvider);
  final routines = ref.watch(trashedRoutinesProvider);
  final workouts = ref.watch(trashedWorkoutsProvider);
  final foods = ref.watch(trashedFoodsProvider);
  final care = ref.watch(trashedCareJobsProvider);
  final wishes = ref.watch(trashedWishItemsProvider);
  final wishCats = ref.watch(trashedWishCategoriesProvider);
  for (final value in <AsyncValue<Object>>[
    tasks,
    projects,
    habits,
    events,
    routines,
    workouts,
    foods,
    care,
    wishes,
    wishCats,
  ]) {
    if (value.hasError) return AsyncError(value.error!, value.stackTrace ?? StackTrace.current);
  }
  if (!tasks.hasValue ||
      !projects.hasValue ||
      !habits.hasValue ||
      !events.hasValue ||
      !routines.hasValue ||
      !workouts.hasValue ||
      !foods.hasValue ||
      !care.hasValue ||
      !wishes.hasValue ||
      !wishCats.hasValue) {
    return const AsyncLoading();
  }

  final items = <BinItem>[
    for (final t in tasks.requireValue)
      BinItem(
        kind: BinKind.mission,
        id: t.id,
        title: t.title,
        deletedAt: t.deletedAt!,
        detail: [if (t.isDone) 'Completed', if (t.isRecurring) t.recurrence!.describe()].join(' · '),
      ),
    for (final p in projects.requireValue)
      BinItem(
        kind: BinKind.project,
        id: p.id,
        title: p.name,
        deletedAt: p.deletedAt!,
        detail: 'Its missions reconnect when restored',
      ),
    for (final h in habits.requireValue)
      BinItem(
        kind: BinKind.habit,
        id: h.id,
        title: h.name,
        deletedAt: h.deletedAt!,
        detail: h.isArchived ? 'Archived · history kept' : 'History kept',
      ),
    for (final e in events.requireValue)
      BinItem(
        kind: BinKind.event,
        id: e.id,
        title: e.title,
        deletedAt: e.deletedAt!,
        detail: e.isRecurring ? '${e.recurrence!.describe()} · history kept' : 'History kept',
      ),
    for (final r in routines.requireValue)
      BinItem(
        kind: BinKind.routine,
        id: r.id,
        title: r.name,
        deletedAt: r.deletedAt!,
        detail: '${r.steps.length} ${r.steps.length == 1 ? 'step' : 'steps'} · history kept',
      ),
    for (final w in workouts.requireValue)
      BinItem(
        kind: BinKind.workout,
        id: w.id,
        title: w.name,
        deletedAt: w.deletedAt!,
        detail:
            '${setCount(w.doneSets)}${w.volume == 0 ? '' : ' · ${ref.watch(unitsProvider).weightOf(w.volume)}'}',
      ),
    for (final f in foods.requireValue)
      BinItem(
        kind: BinKind.food,
        id: f.id,
        title: f.name,
        deletedAt: f.deletedAt!,
        detail: '${f.serving} · ${formatKcal(f.macros.kcal)} kcal',
      ),
    for (final j in care.requireValue)
      BinItem(
        kind: BinKind.careJob,
        id: j.id,
        title: j.title,
        deletedAt: j.deletedAt!,
        detail: '${j.schedule.describe()} · history kept',
      ),
    for (final w in wishes.requireValue)
      BinItem(
        kind: BinKind.wishItem,
        id: w.id,
        title: w.name,
        deletedAt: w.deletedAt!,
        detail: w.status.label,
      ),
    for (final c in wishCats.requireValue)
      BinItem(
        kind: BinKind.wishCategory,
        id: c.id,
        title: c.name,
        deletedAt: c.deletedAt!,
        detail: 'Its items stay on the list',
      ),
  ]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
  return AsyncData(items);
});

/// Restore and permanent deletion for any [BinItem].
class RecycleBinActions {
  RecycleBinActions(
    this._tasks,
    this._habits,
    this._calendar,
    this._routines,
    this._workouts,
    this._nutrition,
    this._care,
    this._wishlist,
  );

  final TaskActions _tasks;
  final HabitActions _habits;
  final CalendarActions _calendar;
  final RoutineActions _routines;
  final WorkoutActions _workouts;
  final NutritionActions _nutrition;
  final HomeCareActions _care;
  final WishlistActions _wishlist;

  Future<void> restore(BinItem item) => switch (item.kind) {
    BinKind.mission => _tasks.restore(item.id),
    BinKind.project => _tasks.restoreProject(item.id),
    BinKind.habit => _habits.restoreFromBin(item.id),
    BinKind.event => _calendar.restore(item.id),
    BinKind.routine => _routines.restore(item.id),
    BinKind.workout => _workouts.restore(item.id),
    BinKind.food => _nutrition.restore(item.id),
    BinKind.careJob => _care.restore(item.id),
    BinKind.wishItem => _wishlist.restore(item.id),
    BinKind.wishCategory => _wishlist.restoreCategory(item.id),
  };

  /// Deletes the item for good. Callers confirm with the user first.
  Future<void> deletePermanently(BinItem item) => switch (item.kind) {
    BinKind.mission => _tasks.deletePermanently(item.id),
    BinKind.project => _tasks.deleteProjectPermanently(item.id),
    BinKind.habit => _habits.deletePermanently(item.id),
    BinKind.event => _calendar.deletePermanently(item.id),
    BinKind.routine => _routines.deletePermanently(item.id),
    BinKind.workout => _workouts.deletePermanently(item.id),
    BinKind.food => _nutrition.deletePermanently(item.id),
    BinKind.careJob => _care.deletePermanently(item.id),
    BinKind.wishItem => _wishlist.deletePermanently(item.id),
    BinKind.wishCategory => _wishlist.deleteCategoryPermanently(item.id),
  };

  /// Permanently deletes everything in the bin. Returns how many records went.
  Future<int> emptyAll() async =>
      await _tasks.emptyTrash() +
      await _habits.emptyTrash() +
      await _calendar.emptyTrash() +
      await _routines.emptyTrash() +
      await _workouts.emptyTrash() +
      await _nutrition.emptyTrash() +
      await _care.emptyTrash() +
      await _wishlist.emptyTrash();
}

final recycleBinActionsProvider = Provider<RecycleBinActions>(
  (ref) => RecycleBinActions(
    ref.watch(taskActionsProvider),
    ref.watch(habitActionsProvider),
    ref.watch(calendarActionsProvider),
    ref.watch(routineActionsProvider),
    ref.watch(workoutActionsProvider),
    ref.watch(nutritionActionsProvider),
    ref.watch(homeCareActionsProvider),
    ref.watch(wishlistActionsProvider),
  ),
);
