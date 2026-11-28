/// Wishlist & Purchase Planner: plain Dart.
library;

/// Where an item stands. [storageValue] is persisted — never renumber.
enum WishStatus {
  want(0, 'Want'),
  planned(1, 'Planned'),
  bought(2, 'Bought');

  const WishStatus(this.storageValue, this.label);

  final int storageValue;
  final String label;

  static WishStatus fromStorage(int v) => values.firstWhere((s) => s.storageValue == v, orElse: () => want);
}

class WishCategory {
  const WishCategory({required this.id, required this.name, this.deletedAt});

  static const maxNameLength = 40;

  final int id;
  final String name;
  final DateTime? deletedAt;

  @override
  bool operator ==(Object other) => other is WishCategory && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

class WishItem {
  const WishItem({
    required this.id,
    required this.name,
    required this.createdAt,
    this.categoryId,
    this.quantity = 1,
    this.priceMinor,
    this.status = WishStatus.want,
    this.notes = '',
    this.link,
    this.boughtAt,
    this.deletedAt,
  });

  final int id;
  final String name;
  final int? categoryId;
  final int quantity;

  /// One item's price in minor units, or null.
  final int? priceMinor;
  final WishStatus status;
  final String notes;
  final String? link;
  final DateTime? boughtAt;
  final DateTime createdAt;
  final DateTime? deletedAt;

  /// Price × quantity, or null without a price.
  int? get totalMinor => priceMinor == null ? null : priceMinor! * quantity;

  WishItemDraft toDraft() => WishItemDraft(
    name: name,
    categoryId: categoryId,
    quantity: quantity,
    priceMinor: priceMinor,
    status: status,
    notes: notes,
    link: link,
  );
}

/// The editable fields of an item, validated before saving.
class WishItemDraft {
  const WishItemDraft({
    required this.name,
    this.categoryId,
    this.quantity = 1,
    this.priceMinor,
    this.status = WishStatus.want,
    this.notes = '',
    this.link,
  });

  static const maxNameLength = 80;
  static const maxQuantity = 999;
  static const maxNotesLength = 500;

  /// A guard against typos: 1 crore in major units.
  static const maxPriceMinor = 1000000000;

  final String name;
  final int? categoryId;
  final int quantity;
  final int? priceMinor;
  final WishStatus status;
  final String notes;
  final String? link;

  /// The first problem, or null when it can be saved.
  String? validate() {
    final n = name.trim();
    if (n.isEmpty) return 'Give the item a name.';
    if (n.length > maxNameLength) return 'Keep the name under $maxNameLength characters.';
    if (quantity < 1 || quantity > maxQuantity) return 'Quantity is 1 to $maxQuantity.';
    if (priceMinor != null && (priceMinor! < 0 || priceMinor! > maxPriceMinor)) {
      return 'That price looks wrong.';
    }
    final l = link?.trim() ?? '';
    if (l.isNotEmpty && !(l.startsWith('http://') || l.startsWith('https://'))) {
      return 'Links start with http:// or https://';
    }
    if (notes.trim().length > maxNotesLength) return 'Keep notes under $maxNotesLength characters.';
    return null;
  }

  WishItemDraft normalized() => WishItemDraft(
    name: name.trim(),
    categoryId: categoryId,
    quantity: quantity,
    priceMinor: priceMinor,
    status: status,
    notes: notes.trim(),
    link: (link?.trim().isEmpty ?? true) ? null : link!.trim(),
  );
}

/// A monthly budget and what's committed against it.
class WishlistSummary {
  const WishlistSummary({
    required this.wantMinor,
    required this.plannedMinor,
    required this.boughtThisMonthMinor,
    required this.budgetMinor,
    required this.unpricedCount,
  });

  /// Totals of items still wanted or planned, and of those bought this month.
  final int wantMinor;
  final int plannedMinor;
  final int boughtThisMonthMinor;

  /// The monthly budget, or null when none is set.
  final int? budgetMinor;

  /// Open items without a price (not in the totals).
  final int unpricedCount;

  /// Budget left after this month's purchases and the planned items; null
  /// without a budget.
  int? get leftMinor => budgetMinor == null ? null : budgetMinor! - boughtThisMonthMinor - plannedMinor;

  static WishlistSummary of(Iterable<WishItem> items, {required DateTime now, int? budgetMinor}) {
    var want = 0, planned = 0, bought = 0, unpriced = 0;
    for (final i in items) {
      if (i.deletedAt != null) continue;
      final total = i.totalMinor;
      switch (i.status) {
        case WishStatus.want:
          if (total == null) {
            unpriced++;
          } else {
            want += total;
          }
        case WishStatus.planned:
          if (total == null) {
            unpriced++;
          } else {
            planned += total;
          }
        case WishStatus.bought:
          final at = i.boughtAt;
          if (total != null && at != null && at.year == now.year && at.month == now.month) bought += total;
      }
    }
    return WishlistSummary(
      wantMinor: want,
      plannedMinor: planned,
      boughtThisMonthMinor: bought,
      budgetMinor: budgetMinor,
      unpricedCount: unpriced,
    );
  }
}

/// "₹1,250" or "₹1,250.50" for [minor] units (100 per major unit).
String formatMoney(int minor, String symbol) {
  final negative = minor < 0;
  final abs = minor.abs();
  final major = abs ~/ 100, cents = abs % 100;
  final grouped = major.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  final fraction = cents == 0 ? '' : '.${cents.toString().padLeft(2, '0')}';
  return '${negative ? '−' : ''}$symbol$grouped$fraction';
}

/// Parses "1250", "1,250.5" or "₹ 99.99" into minor units; null when blank
/// or not a number.
int? parseMoney(String text) {
  final cleaned = text.replaceAll(RegExp(r'[^0-9.]'), '');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null) return null;
  return (value * 100).round();
}
