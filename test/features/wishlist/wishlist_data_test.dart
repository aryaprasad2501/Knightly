import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/features/recycle_bin/domain/bin_item.dart';
import 'package:knightly/features/recycle_bin/application/recycle_bin_providers.dart';
import 'package:knightly/features/insights/domain/weekly_review.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/core/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knightly/core/database/app_database.dart';
import 'package:knightly/core/sync/sync_engine.dart';
import 'package:knightly/features/wishlist/data/wishlist_repository.dart';
import 'package:knightly/features/wishlist/domain/wishlist.dart';

import '../../core/sync/fake_cloud.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  var now = DateTime(2026, 11, 28, 18);

  group('money', () {
    test('formats with grouping and only the paise that exist', () {
      expect(formatMoney(125000, '₹'), '₹1,250');
      expect(formatMoney(125050, '₹'), '₹1,250.50');
      expect(formatMoney(123456789, r'$'), r'$1,234,567.89');
      expect(formatMoney(-5000, '₹'), '−₹50');
    });

    test('parses typed amounts', () {
      expect(parseMoney('1,250'), 125000);
      expect(parseMoney('₹ 99.99'), 9999);
      expect(parseMoney(''), isNull);
    });
  });

  group('draft and summary', () {
    test('validation', () {
      expect(const WishItemDraft(name: ' ').validate(), 'Give the item a name.');
      expect(const WishItemDraft(name: 'Mug', quantity: 0).validate(), contains('Quantity'));
      expect(const WishItemDraft(name: 'Mug', link: 'shop.com/mug').validate(), contains('http'));
      expect(
        const WishItemDraft(name: 'Mug', priceMinor: 29900, link: 'https://shop/mug').validate(),
        isNull,
      );
    });

    test('totals: want and planned open items, bought only this month; unpriced counted apart', () {
      WishItem item(WishStatus s, int? price, {int qty = 1, DateTime? bought}) => WishItem(
        id: 1,
        name: 'x',
        createdAt: now,
        status: s,
        priceMinor: price,
        quantity: qty,
        boughtAt: bought,
      );
      final summary = WishlistSummary.of(
        [
          item(WishStatus.want, 10000, qty: 2),
          item(WishStatus.planned, 50000),
          item(WishStatus.planned, null),
          item(WishStatus.bought, 30000, bought: now),
          item(WishStatus.bought, 99900, bought: DateTime(2026, 10, 3)),
        ],
        now: now,
        budgetMinor: 100000,
      );
      expect(
        (summary.wantMinor, summary.plannedMinor, summary.boughtThisMonthMinor, summary.unpricedCount),
        (20000, 50000, 30000, 1),
      );
      expect(summary.leftMinor, 20000);
    });
  });

  group('repository', () {
    late AppDatabase db;
    late WishlistRepository repo;
    setUp(() {
      now = DateTime(2026, 11, 28, 18);
      db = AppDatabase(NativeDatabase.memory());
      repo = WishlistRepository(db, clock: () => now);
    });
    tearDown(() => db.close());

    test('marking bought stamps the date once; going back clears it', () async {
      final id = await repo.create(const WishItemDraft(name: 'Kettle', priceMinor: 199900));
      await repo.setStatus(id, WishStatus.bought);
      final first = (await repo.watchItems().first).single.boughtAt;
      expect(first, now);
      now = now.add(const Duration(days: 1));
      await repo.update(
        id,
        const WishItemDraft(name: 'Electric kettle', priceMinor: 199900, status: WishStatus.bought),
      );
      expect((await repo.watchItems().first).single.boughtAt, first, reason: 'still the day it was bought');
      await repo.setStatus(id, WishStatus.planned);
      expect((await repo.watchItems().first).single.boughtAt, isNull);
    });

    test('a category in the Recycle Bin keeps its items; deleting it for good uncategorizes them', () async {
      final kitchen = await repo.createCategory(' Kitchen ');
      final id = await repo.create(WishItemDraft(name: 'Pan', categoryId: kitchen));
      await repo.trashCategory(kitchen);
      expect(await repo.watchCategories().first, isEmpty);
      expect((await repo.watchItems().first).single.categoryId, kitchen);
      await repo.deleteCategoryPermanently(kitchen);
      expect((await repo.watchItems().first).single.categoryId, isNull);
      await repo.trash(id);
      expect(await repo.watchItems().first, isEmpty);
      await repo.restore(id);
      expect((await repo.watchItems().first).single.name, 'Pan');
    });

    test('bad drafts and names are refused', () {
      expect(() => repo.create(const WishItemDraft(name: '')), throwsA(isA<WishlistValidationException>()));
      expect(() => repo.createCategory('  '), throwsA(isA<WishlistValidationException>()));
    });
  });

  test('items sync with their category to another phone', () async {
    final cloud = FakeCloud();
    final a = AppDatabase(NativeDatabase.memory()), b = AppDatabase(NativeDatabase.memory());
    addTearDown(a.close);
    addTearDown(b.close);
    final ra = WishlistRepository(a, clock: () => now);
    final gifts = await ra.createCategory('Gifts');
    await ra.create(WishItemDraft(name: 'Book for Mum', categoryId: gifts, priceMinor: 49900));
    await SyncEngine(a, cloud, deviceId: 'a').sync();
    await SyncEngine(b, cloud, deviceId: 'b').sync();
    final rb = WishlistRepository(b);
    final cat = (await rb.watchCategories().first).single;
    final item = (await rb.watchItems().first).single;
    expect((cat.name, item.name, item.categoryId, item.priceMinor), ('Gifts', 'Book for Mum', cat.id, 49900));
  });

  test('the weekly review says what was bought this week', () {
    final today = CalendarDate(2026, 11, 28);
    final line = spendLine(
      [
        (DateTime(2026, 11, 27, 12), 125000),
        (DateTime(2026, 11, 28, 9), 5000),
        (DateTime(2026, 11, 1), 99900),
      ],
      today,
      (m) => formatMoney(m, '₹'),
    )!;
    expect(line.text, 'You bought 2 things from your wishlist this week, for ₹1,300.');
    expect(spendLine(const [], today, (m) => '$m'), isNull);
  });

  test('deleted items and categories show in the Recycle Bin and come back from it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(container.dispose);
    final repo = WishlistRepository(db, clock: () => now);
    final cat = await repo.createCategory('Tech');
    final id = await repo.create(WishItemDraft(name: 'Charger', categoryId: cat));
    await repo.trash(id);
    await repo.trashCategory(cat);
    container.listen(binItemsProvider, (_, _) {});
    List<BinItem> bin() => container.read(binItemsProvider).value ?? const [];
    for (var i = 0; i < 50 && bin().length < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(
      {for (final b in bin()) (b.kind, b.title)},
      {(BinKind.wishItem, 'Charger'), (BinKind.wishCategory, 'Tech')},
    );
    final actions = container.read(recycleBinActionsProvider);
    for (final b in bin()) {
      await actions.restore(b);
    }
    expect((await repo.watchItems().first).single.name, 'Charger');
    expect((await repo.watchCategories().first).single.name, 'Tech');
  });
}
