import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_progress_bar.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/k_tone.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/wishlist_providers.dart';
import '../domain/wishlist.dart';
import 'wish_item_editor.dart';

/// One wishlist item: name, price × quantity, category, and a status button
/// that moves it along (Want → Planned → Bought). Tap to edit; swipe left to
/// delete (Recycle Bin, with Undo).
class WishItemTile extends ConsumerWidget {
  const WishItemTile({super.key, required this.item, this.categoryName, required this.symbol});

  final WishItem item;
  final String? categoryName;
  final String symbol;

  static WishStatus _next(WishStatus s) => switch (s) {
    WishStatus.want => WishStatus.planned,
    WishStatus.planned => WishStatus.bought,
    WishStatus.bought => WishStatus.want,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final text = context.textStyles;
    final actions = ref.read(wishlistActionsProvider);
    final bought = item.status == WishStatus.bought;
    final total = item.totalMinor;
    final tone = switch (item.status) {
      WishStatus.want => KTone.neutral,
      WishStatus.planned => KTone.accent,
      WishStatus.bought => KTone.success,
    };
    final meta = [
      if (total != null)
        item.quantity > 1
            ? '${formatMoney(total, symbol)} (${item.quantity} × ${formatMoney(item.priceMinor!, symbol)})'
            : formatMoney(total, symbol)
      else if (item.quantity > 1)
        '× ${item.quantity}',
      ?categoryName,
      if (item.link != null) 'Link',
    ];

    return Semantics(
      container: true,
      child: Dismissible(
        key: ValueKey('wish-${item.id}'),
        direction: DismissDirection.endToStart,
        background: ColoredBox(
          color: KTone.danger.fill(p),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpacing.xl),
            child: Align(
              alignment: Alignment.centerRight,
              child: KIcon(KGlyphs.trash, color: KTone.danger.foreground(p)),
            ),
          ),
        ),
        confirmDismiss: (_) async {
          final messenger = ScaffoldMessenger.of(context);
          await actions.trash(item.id);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('${item.name} moved to Recycle Bin'),
                action: SnackBarAction(label: 'Undo', onPressed: () => actions.restore(item.id)),
              ),
            );
          return false; // the list updates from the database
        },
        child: InkWell(
          onTap: () => showWishItemEditor(context, item: item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(KSpacing.lg, KSpacing.sm, KSpacing.sm, KSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: text.bodyLarge?.copyWith(
                          color: bought ? p.textMuted : p.textPrimary,
                          decoration: bought ? TextDecoration.lineThrough : null,
                          decorationColor: p.textMuted,
                        ),
                      ),
                      if (meta.isNotEmpty)
                        Text(meta.join(' · '), style: text.bodySmall?.copyWith(color: p.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: KSpacing.sm),
                Semantics(
                  button: true,
                  label: '${item.status.label}. Tap to mark ${_next(item.status).label.toLowerCase()}',
                  excludeSemantics: true,
                  onTap: () => actions.setStatus(item.id, _next(item.status)),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => actions.setStatus(item.id, _next(item.status)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: tone.fill(p),
                            borderRadius: BorderRadius.circular(KRadius.pill),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: KSpacing.md,
                              vertical: KSpacing.xs,
                            ),
                            child: Text(
                              item.status.label,
                              style: text.labelMedium?.copyWith(color: tone.foreground(p)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// This month against the budget: bought + planned, and what's left.
class WishBudgetBar extends StatelessWidget {
  const WishBudgetBar({super.key, required this.summary, required this.symbol});

  final WishlistSummary summary;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    final budget = summary.budgetMinor;
    final used = summary.boughtThisMonthMinor + summary.plannedMinor;
    if (budget == null) {
      return Text(
        'Bought this month: ${formatMoney(summary.boughtThisMonthMinor, symbol)} · '
        'planned ${formatMoney(summary.plannedMinor, symbol)}',
        style: text.bodySmall?.copyWith(color: p.textSecondary),
      );
    }
    final left = summary.leftMinor!;
    return KProgressBar(
      value: budget == 0 ? 1 : (used / budget).clamp(0.0, 1.0),
      label: 'This month · ${formatMoney(used, symbol)} of ${formatMoney(budget, symbol)}',
      valueLabel: left >= 0 ? '${formatMoney(left, symbol)} left' : '${formatMoney(-left, symbol)} over',
      tone: left >= 0 ? KTone.accent : KTone.danger,
    );
  }
}
