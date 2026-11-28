import 'package:drift/drift.dart';

import '../../../core/database/ids.dart';

/// The evening review of one day: a 1–5 rating and a note. Added in schema
/// v19. One row per day ([date] is unique).
@DataClassName('DayReviewRow')
class DayReviews extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Stable id across devices and backups (see `newUuid`).
  TextColumn get uuid => text().clientDefault(newUuid).unique()();

  /// The day reviewed, `yyyy-MM-dd`.
  TextColumn get date => text().unique()();

  /// How the day went, 1 (rough) to 5 (great); null when only a note was left.
  IntColumn get rating => integer().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
