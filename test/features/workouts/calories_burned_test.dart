import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/features/workouts/domain/calories_burned.dart';
import 'package:knightly/features/workouts/domain/workout.dart';

void main() {
  final start = DateTime(2026, 12, 2, 7);
  final now = DateTime(2026, 12, 2, 12);

  WorkoutSet set(String exercise, {bool done = true, int order = 0}) => WorkoutSet(
    id: order,
    exerciseId: exercise,
    exerciseName: exercise,
    exerciseOrder: 0,
    setOrder: order,
    reps: 10,
    done: done,
  );

  String? category(String id) => switch (id) {
    'run' => 'cardio',
    'squat' => 'strength',
    'stretch' => 'stretching',
    _ => null,
  };

  Workout workout(
    List<WorkoutSet> sets, {
    Duration length = const Duration(hours: 1),
    bool finished = true,
  }) => Workout(
    id: 1,
    name: 'W',
    startedAt: start,
    finishedAt: finished ? start.add(length) : null,
    sets: sets,
  );

  test('an hour of strength at 70 kg is MET 5 × 70 × 1 = 350 kcal', () {
    expect(workoutCalories(workout([set('squat')]), weightKg: 70, categoryOf: category, now: now), 350);
  });

  test('mixed sets average their MET by count', () {
    // 2 cardio (7.0) + 2 strength (5.0) → 6.0 × 60 kg × 0.5 h = 180.
    final w = workout([
      set('run'),
      set('run', order: 1),
      set('squat', order: 2),
      set('squat', order: 3),
    ], length: const Duration(minutes: 30));
    expect(workoutCalories(w, weightKg: 60, categoryOf: category, now: now), 180);
  });

  test('only done sets count when some are done; unknown categories count as strength', () {
    final w = workout([set('stretch'), set('mystery', done: false, order: 1)]);
    expect(workoutCalories(w, weightKg: 100, categoryOf: category, now: now), 230);
  });

  test('no weight means no number, never a guess', () {
    expect(workoutCalories(workout([set('squat')]), weightKg: null, categoryOf: category, now: now), isNull);
  });

  test('an empty workout burns nothing; a forgotten one counts at most 3 h', () {
    expect(workoutCalories(workout(const []), weightKg: 70, categoryOf: category, now: now), 0);
    final long = workout([set('squat')], length: const Duration(hours: 9));
    expect(workoutCalories(long, weightKg: 70, categoryOf: category, now: now), 1050);
  });

  test('an active workout counts up to now', () {
    final active = workout([set('squat')], finished: false);
    expect(
      workoutCalories(
        active,
        weightKg: 70,
        categoryOf: category,
        now: start.add(const Duration(minutes: 30)),
      ),
      175,
    );
  });
}
