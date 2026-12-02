import 'workout.dart';

/// Energy for exercise from the Compendium of Physical Activities:
/// kcal = MET × body weight (kg) × hours. Plain Dart.
///
/// MET by exercise category (exercise library `category`):
/// cardio 7.0 · plyometrics 8.0 · olympic weightlifting, powerlifting and
/// strongman 6.0 · strength 5.0 · stretching 2.3.
double metForCategory(String? category) => switch (category) {
  'cardio' => 7.0,
  'plyometrics' => 8.0,
  'olympic weightlifting' || 'powerlifting' || 'strongman' => 6.0,
  'stretching' => 2.3,
  _ => 5.0,
};

/// Longest stretch counted: a workout left open for hours is not hours of exercise.
const maxCountedWorkout = Duration(hours: 3);

/// Calories burned in [workout], or null when the body weight is unknown
/// (never guessed). An active workout counts up to [now]. The MET is the
/// average over its sets (done sets when there are any), weighted by count.
int? workoutCalories(
  Workout workout, {
  required double? weightKg,
  required String? Function(String exerciseId) categoryOf,
  required DateTime now,
}) {
  if (weightKg == null || weightKg <= 0) return null;
  final sets = workout.sets.any((s) => s.done) ? workout.sets.where((s) => s.done).toList() : workout.sets;
  if (sets.isEmpty) return 0;
  var elapsed = (workout.finishedAt ?? now).difference(workout.startedAt);
  if (elapsed.isNegative) return 0;
  if (elapsed > maxCountedWorkout) elapsed = maxCountedWorkout;
  final met = sets.fold(0.0, (sum, s) => sum + metForCategory(categoryOf(s.exerciseId))) / sets.length;
  return (met * weightKg * elapsed.inSeconds / 3600).round();
}
