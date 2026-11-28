import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../domain/day_review.dart';

/// Evening reviews in the local database.
class DayReviewRepository {
  DayReviewRepository(this._db, {Clock clock = DateTime.now}) : _clock = clock;

  final AppDatabase _db;
  final Clock _clock;

  /// A review's id is fixed by its day, so two phones reviewing the same day
  /// meet on one record when syncing (the newer one wins).
  static String uuidFor(CalendarDate date) =>
      '00000000-0000-4000-8000-00${date.toStorage().replaceAll('-', '')}00';

  /// Reviews from [since] on, newest first.
  Stream<List<DayReview>> watchSince(CalendarDate since) {
    final query = _db.select(_db.dayReviews)
      ..where((r) => r.date.isBiggerOrEqualValue(since.toStorage()))
      ..orderBy([(r) => OrderingTerm.desc(r.date)]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          if (_parse(r.date) case final d?) DayReview(date: d, rating: r.rating, note: r.note),
      ],
    );
  }

  /// Saves the review of [date] (replacing an earlier one for that day).
  Future<void> save(CalendarDate date, {int? rating, String note = ''}) async {
    final problem = DayReview.validate(rating, note);
    if (problem != null) throw ArgumentError(problem);
    final now = _clock();
    await _db
        .into(_db.dayReviews)
        .insert(
          DayReviewsCompanion.insert(
            uuid: Value(uuidFor(date)),
            date: date.toStorage(),
            rating: Value(rating),
            note: Value(note.trim()),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          onConflict: DoUpdate(
            (_) =>
                DayReviewsCompanion(rating: Value(rating), note: Value(note.trim()), updatedAt: Value(now)),
            target: [_db.dayReviews.date],
          ),
        );
  }

  static CalendarDate? _parse(String value) {
    try {
      return CalendarDate.parse(value);
    } on FormatException {
      return null;
    }
  }
}

final dayReviewRepositoryProvider = Provider<DayReviewRepository>(
  (ref) => DayReviewRepository(ref.watch(appDatabaseProvider), clock: ref.watch(clockProvider)),
);
