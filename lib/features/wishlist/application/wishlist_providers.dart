import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../settings/data/settings_repository.dart';
import '../data/wishlist_repository.dart';
import '../domain/wishlist.dart';

/// Wishlist items (Recycle Bin excluded). Public: search and Insights read it.
final wishItemsProvider = StreamProvider<List<WishItem>>(
  (ref) => ref.watch(wishlistRepositoryProvider).watchItems(),
);

final wishCategoriesProvider = StreamProvider<List<WishCategory>>(
  (ref) => ref.watch(wishlistRepositoryProvider).watchCategories(),
);

/// Public: the Recycle Bin lists them.
final trashedWishItemsProvider = StreamProvider<List<WishItem>>(
  (ref) => ref.watch(wishlistRepositoryProvider).watchTrashedItems(),
);

/// Public: the Recycle Bin lists them.
final trashedWishCategoriesProvider = StreamProvider<List<WishCategory>>(
  (ref) => ref.watch(wishlistRepositoryProvider).watchTrashedCategories(),
);

/// The wishlist's money settings: currency symbol (₹ by default) and an
/// optional monthly budget in minor units. Stored as `wishlist.currency` and
/// `wishlist.budget`.
class WishlistSettings {
  const WishlistSettings({this.symbol = '₹', this.budgetMinor});

  final String symbol;
  final int? budgetMinor;
}

class WishlistSettingsController extends AsyncNotifier<WishlistSettings> {
  static const currencyKey = 'wishlist.currency';
  static const budgetKey = 'wishlist.budget';

  @override
  Future<WishlistSettings> build() async {
    final settings = ref.watch(settingsRepositoryProvider);
    final symbol = await settings.read(currencyKey);
    final budget = int.tryParse(await settings.read(budgetKey) ?? '');
    return WishlistSettings(
      symbol: symbol == null || symbol.isEmpty ? '₹' : symbol,
      budgetMinor: budget == null || budget <= 0 ? null : budget,
    );
  }

  Future<void> setBudget(int? minor) async {
    await ref.read(settingsRepositoryProvider).write(budgetKey, minor == null || minor <= 0 ? '' : '$minor');
    ref.invalidateSelf();
  }

  Future<void> setSymbol(String symbol) async {
    final s = symbol.trim();
    await ref.read(settingsRepositoryProvider).write(currencyKey, s.isEmpty ? '₹' : s);
    ref.invalidateSelf();
  }
}

final wishlistSettingsProvider = AsyncNotifierProvider<WishlistSettingsController, WishlistSettings>(
  WishlistSettingsController.new,
);

/// Budget and totals for this month.
final wishlistSummaryProvider = Provider<AsyncValue<WishlistSummary>>((ref) {
  final items = ref.watch(wishItemsProvider);
  final settings = ref.watch(wishlistSettingsProvider).value ?? const WishlistSettings();
  final now = ref.watch(clockProvider)();
  return items.whenData((all) => WishlistSummary.of(all, now: now, budgetMinor: settings.budgetMinor));
});

/// What screens may do; widgets never touch the repository.
class WishlistActions {
  WishlistActions(this._repo);

  final WishlistRepository _repo;

  Future<int> create(WishItemDraft draft) => _repo.create(draft);
  Future<void> update(int id, WishItemDraft draft) => _repo.update(id, draft);
  Future<void> setStatus(int id, WishStatus status) => _repo.setStatus(id, status);
  Future<void> trash(int id) => _repo.trash(id);
  Future<void> restore(int id) => _repo.restore(id);
  Future<void> deletePermanently(int id) => _repo.deletePermanently(id);
  Future<int> emptyTrash() => _repo.emptyTrash();
  Future<int> createCategory(String name) => _repo.createCategory(name);
  Future<void> renameCategory(int id, String name) => _repo.renameCategory(id, name);
  Future<void> trashCategory(int id) => _repo.trashCategory(id);
  Future<void> restoreCategory(int id) => _repo.restoreCategory(id);
  Future<void> deleteCategoryPermanently(int id) => _repo.deleteCategoryPermanently(id);
}

final wishlistActionsProvider = Provider<WishlistActions>(
  (ref) => WishlistActions(ref.watch(wishlistRepositoryProvider)),
);
