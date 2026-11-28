import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/time/clock.dart';
import '../domain/wishlist.dart';

/// A wishlist draft or category name that can't be saved. [message] is
/// user-facing.
class WishlistValidationException implements Exception {
  const WishlistValidationException(this.message);

  final String message;

  @override
  String toString() => 'WishlistValidationException: $message';
}

/// Wishlist items and categories in the local database.
class WishlistRepository {
  WishlistRepository(this._db, {Clock clock = DateTime.now}) : _clock = clock;

  final AppDatabase _db;
  final Clock _clock;

  // ---- Reads ----------------------------------------------------------------

  /// Items outside the Recycle Bin: open ones by status, then bought ones
  /// newest first.
  Stream<List<WishItem>> watchItems() {
    final query = _db.select(_db.wishItems)
      ..where((i) => i.deletedAt.isNull())
      ..orderBy([(i) => OrderingTerm.asc(i.status), (i) => OrderingTerm.desc(i.createdAt)]);
    return query.watch().map((rows) => rows.map(_toItem).toList());
  }

  Stream<List<WishItem>> watchTrashedItems() {
    final query = _db.select(_db.wishItems)
      ..where((i) => i.deletedAt.isNotNull())
      ..orderBy([(i) => OrderingTerm.desc(i.deletedAt)]);
    return query.watch().map((rows) => rows.map(_toItem).toList());
  }

  Stream<List<WishCategory>> watchCategories() {
    final query = _db.select(_db.wishCategories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.name)]);
    return query.watch().map((rows) => rows.map(_toCategory).toList());
  }

  Stream<List<WishCategory>> watchTrashedCategories() {
    final query = _db.select(_db.wishCategories)
      ..where((c) => c.deletedAt.isNotNull())
      ..orderBy([(c) => OrderingTerm.desc(c.deletedAt)]);
    return query.watch().map((rows) => rows.map(_toCategory).toList());
  }

  // ---- Items ----------------------------------------------------------------

  Future<int> create(WishItemDraft draft) {
    final d = _checked(draft);
    final now = _clock();
    return _db
        .into(_db.wishItems)
        .insert(
          WishItemsCompanion.insert(
            name: d.name,
            categoryId: Value(d.categoryId),
            quantity: Value(d.quantity),
            priceMinor: Value(d.priceMinor),
            status: Value(d.status.storageValue),
            notes: Value(d.notes),
            link: Value(d.link),
            boughtAt: Value(d.status == WishStatus.bought ? now : null),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> update(int id, WishItemDraft draft) => _db.transaction(() async {
    final d = _checked(draft);
    final row = await (_db.select(_db.wishItems)..where((i) => i.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final now = _clock();
    await (_db.update(_db.wishItems)..where((i) => i.id.equals(id))).write(
      WishItemsCompanion(
        name: Value(d.name),
        categoryId: Value(d.categoryId),
        quantity: Value(d.quantity),
        priceMinor: Value(d.priceMinor),
        status: Value(d.status.storageValue),
        notes: Value(d.notes),
        link: Value(d.link),
        boughtAt: Value(_boughtAt(row, d.status, now)),
        updatedAt: Value(now),
      ),
    );
  });

  /// Moves an item along (want → planned → bought), stamping when it was
  /// bought; going back from bought clears the date.
  Future<void> setStatus(int id, WishStatus status) => _db.transaction(() async {
    final row = await (_db.select(_db.wishItems)..where((i) => i.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final now = _clock();
    await (_db.update(_db.wishItems)..where((i) => i.id.equals(id))).write(
      WishItemsCompanion(
        status: Value(status.storageValue),
        boughtAt: Value(_boughtAt(row, status, now)),
        updatedAt: Value(now),
      ),
    );
  });

  /// Keeps the first purchase date when an item stays bought.
  static DateTime? _boughtAt(WishItemRow row, WishStatus status, DateTime now) =>
      status != WishStatus.bought ? null : (row.boughtAt ?? now);

  Future<void> trash(int id) => (_db.update(_db.wishItems)..where((i) => i.id.equals(id))).write(
    WishItemsCompanion(deletedAt: Value(_clock()), updatedAt: Value(_clock())),
  );

  Future<void> restore(int id) => (_db.update(_db.wishItems)..where((i) => i.id.equals(id))).write(
    WishItemsCompanion(deletedAt: const Value(null), updatedAt: Value(_clock())),
  );

  Future<void> deletePermanently(int id) => (_db.delete(_db.wishItems)..where((i) => i.id.equals(id))).go();

  /// Deletes every wishlist item and category in the Recycle Bin.
  Future<int> emptyTrash() => _db.transaction(() async {
    final items = await (_db.delete(_db.wishItems)..where((i) => i.deletedAt.isNotNull())).go();
    final cats = await (_db.delete(_db.wishCategories)..where((c) => c.deletedAt.isNotNull())).go();
    return items + cats;
  });

  // ---- Categories -----------------------------------------------------------

  Future<int> createCategory(String name) =>
      _db.into(_db.wishCategories).insert(WishCategoriesCompanion.insert(name: _checkedName(name)));

  Future<void> renameCategory(int id, String name) =>
      (_db.update(_db.wishCategories)..where((c) => c.id.equals(id))).write(
        WishCategoriesCompanion(name: Value(_checkedName(name)), updatedAt: Value(_clock())),
      );

  /// To the Recycle Bin; its items show as uncategorized until it's restored.
  Future<void> trashCategory(int id) => (_db.update(_db.wishCategories)..where((c) => c.id.equals(id))).write(
    WishCategoriesCompanion(deletedAt: Value(_clock()), updatedAt: Value(_clock())),
  );

  Future<void> restoreCategory(int id) => (_db.update(_db.wishCategories)..where((c) => c.id.equals(id)))
      .write(WishCategoriesCompanion(deletedAt: const Value(null), updatedAt: Value(_clock())));

  /// For good; its items stay, without a category.
  Future<void> deleteCategoryPermanently(int id) =>
      (_db.delete(_db.wishCategories)..where((c) => c.id.equals(id))).go();

  // ---- Helpers --------------------------------------------------------------

  WishItemDraft _checked(WishItemDraft draft) {
    final problem = draft.validate();
    if (problem != null) throw WishlistValidationException(problem);
    return draft.normalized();
  }

  static String _checkedName(String name) {
    final n = name.trim();
    if (n.isEmpty) throw const WishlistValidationException('Give the category a name.');
    if (n.length > WishCategory.maxNameLength) {
      throw const WishlistValidationException(
        'Keep the name under ${WishCategory.maxNameLength} characters.',
      );
    }
    return n;
  }

  static WishItem _toItem(WishItemRow r) => WishItem(
    id: r.id,
    name: r.name,
    categoryId: r.categoryId,
    quantity: r.quantity,
    priceMinor: r.priceMinor,
    status: WishStatus.fromStorage(r.status),
    notes: r.notes,
    link: r.link,
    boughtAt: r.boughtAt,
    createdAt: r.createdAt,
    deletedAt: r.deletedAt,
  );

  static WishCategory _toCategory(WishCategoryRow r) =>
      WishCategory(id: r.id, name: r.name, deletedAt: r.deletedAt);
}

final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => WishlistRepository(ref.watch(appDatabaseProvider), clock: ref.watch(clockProvider)),
);
