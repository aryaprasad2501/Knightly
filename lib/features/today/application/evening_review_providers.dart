import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../data/day_review_repository.dart';
import '../domain/day_review.dart';

/// The evening review card appears on Home from this hour (7 pm).
const eveningReviewFromHour = 19;

/// Reviews of the last 60 days, newest first. Public: Insights reads them.
final dayReviewsProvider = StreamProvider<List<DayReview>>((ref) {
  final since = ref.watch(todayProvider).addDays(-60);
  return ref.watch(dayReviewRepositoryProvider).watchSince(since);
});

/// Today's review, or null.
final todayReviewProvider = Provider<DayReview?>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(dayReviewsProvider).value?.where((r) => r.date == today).firstOrNull;
});
