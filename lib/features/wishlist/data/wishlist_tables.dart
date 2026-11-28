import 'package:drift/drift.dart';

import '../../../core/database/ids.dart';

/// Wishlist categories ("Kitchen", "Gifts"…). Added in schema v21.
@DataClassName('WishCategoryRow')
class WishCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().clientDefault(newUuid).unique()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// In the Recycle Bin. Its items keep the link (shown uncategorized
  /// meanwhile), so restoring reconnects them.
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

/// Things to buy. Added in schema v21.
@DataClassName('WishItemRow')
@TableIndex(name: 'wish_items_status', columns: {#status})
class WishItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().clientDefault(newUuid).unique()();

  /// Null = uncategorized. Deleting a category for good keeps its items.
  IntColumn get categoryId =>
      integer().nullable().references(WishCategories, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  /// Price of one, in minor units (paise, cents); null when not known yet.
  IntColumn get priceMinor => integer().nullable()();

  /// `WishStatus.storageValue`: 0 want, 1 planned, 2 bought.
  IntColumn get status => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// A shop or product page, `http(s)://…`.
  TextColumn get link => text().nullable()();
  DateTimeColumn get boughtAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}
