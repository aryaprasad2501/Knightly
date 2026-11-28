import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_art_header.dart';
import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_chip.dart';
import '../../../core/design/components/k_confirmation_dialog.dart';
import '../../../core/design/components/k_divider.dart';
import '../../../core/design/components/k_empty_state.dart';
import '../../../core/design/components/k_icon_button.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/layout/k_page.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/wishlist_providers.dart';
import '../data/wishlist_repository.dart';
import '../domain/wishlist.dart';
import 'wish_item_editor.dart';
import 'wish_widgets.dart';

/// Which items the list shows.
enum WishFilter {
  open('To buy'),
  want('Want'),
  planned('Planned'),
  bought('Bought'),
  all('All');

  const WishFilter(this.label);

  final String label;

  bool matches(WishItem i) => switch (this) {
    WishFilter.open => i.status != WishStatus.bought,
    WishFilter.want => i.status == WishStatus.want,
    WishFilter.planned => i.status == WishStatus.planned,
    WishFilter.bought => i.status == WishStatus.bought,
    WishFilter.all => true,
  };
}

/// Wishlist & Purchase Planner: items by category, the month's budget, and
/// filters by status.
class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  WishFilter _filter = WishFilter.open;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    final items = ref.watch(wishItemsProvider).value ?? const <WishItem>[];
    final categories = ref.watch(wishCategoriesProvider).value ?? const <WishCategory>[];
    final settings = ref.watch(wishlistSettingsProvider).value ?? const WishlistSettings();
    final summary = ref.watch(wishlistSummaryProvider).value;
    final shown = items.where(_filter.matches).toList();
    final known = {for (final c in categories) c.id};
    final byCategory = <int?, List<WishItem>>{};
    for (final i in shown) {
      // An item whose category is in the Recycle Bin shows as uncategorized.
      (byCategory[known.contains(i.categoryId) ? i.categoryId : null] ??= []).add(i);
    }

    Widget group(String title, List<WishItem> list, {WishCategory? category}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KSectionHeader(
          '$title · ${list.length}',
          actionLabel: category == null ? null : 'Edit',
          onAction: category == null ? null : () => _editCategory(category),
        ),
        KSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, item) in list.indexed) ...[
                if (i > 0) const KDivider(indent: KSpacing.lg, spacing: 0),
                WishItemTile(key: ValueKey(item.id), item: item, symbol: settings.symbol),
              ],
            ],
          ),
        ),
        const SizedBox(height: KSpacing.lg),
      ],
    );

    return KSubpage(
      title: 'Wishlist',
      actions: [
        KIconButton(glyph: KGlyphs.plus, tooltip: 'Add item', onPressed: () => showWishItemEditor(context)),
      ],
      children: [
        if (summary != null)
          KSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KArtHeader(
                  image: AssetImage(
                    context.byStyle('assets/panels/dk_wishlist.webp', 'assets/panels/sc_wishlist.webp'),
                  ),
                  height: 200,
                  child: Semantics(
                    container: true,
                    excludeSemantics: true,
                    label: _headline(items, summary, settings.symbol),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WANT · PLAN · BUY',
                          style: text.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 1.4),
                        ),
                        Text(switch (items.where((i) => i.status != WishStatus.bought).length) {
                          0 => 'Nothing to buy',
                          final n => '$n to buy',
                        }, style: context.numerals.hero),
                        Text(
                          'Still wanted ${formatMoney(summary.wantMinor, settings.symbol)}',
                          style: text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(KSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WishBudgetBar(summary: summary, symbol: settings.symbol),
                      if (summary.unpricedCount > 0) ...[
                        const SizedBox(height: KSpacing.xs),
                        Text(
                          '${summary.unpricedCount} item${summary.unpricedCount == 1 ? '' : 's'} without a price',
                          style: text.bodySmall?.copyWith(color: p.textMuted),
                        ),
                      ],
                      const SizedBox(height: KSpacing.sm),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: KButton(
                          label: settings.budgetMinor == null ? 'Set a monthly budget' : 'Edit budget',
                          variant: KButtonVariant.secondary,
                          size: KButtonSize.compact,
                          onPressed: () => showWishBudgetSheet(context, settings),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: KSpacing.lg),
        Wrap(
          spacing: KSpacing.sm,
          runSpacing: KSpacing.sm,
          children: [
            for (final f in WishFilter.values)
              KChip(label: f.label, selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
          ],
        ),
        const SizedBox(height: KSpacing.lg),
        if (shown.isEmpty)
          KSurface(
            child: KEmptyState(
              glyph: KGlyphs.spark,
              title: items.isEmpty ? 'Nothing on your list yet' : 'Nothing here',
              message: items.isEmpty
                  ? 'Add things you want to buy, with a price, and plan them against a monthly budget.'
                  : 'Try another filter.',
              action: items.isEmpty
                  ? KButton(
                      label: 'Add item',
                      glyph: KGlyphs.plus,
                      onPressed: () => showWishItemEditor(context),
                    )
                  : null,
            ),
          )
        else ...[
          for (final c in categories)
            if (byCategory[c.id] case final list?) group(c.name, list, category: c),
          if (byCategory[null] case final list?) group('No category', list),
        ],
        Center(
          child: KButton(
            label: 'New category',
            glyph: KGlyphs.plus,
            variant: KButtonVariant.secondary,
            size: KButtonSize.compact,
            onPressed: () => showNewWishCategory(context, ref),
          ),
        ),
        const SizedBox(height: KSpacing.sm),
        Text(
          'Tap a status to move it along · swipe left to delete',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: p.textMuted),
        ),
      ],
    );
  }

  static String _headline(List<WishItem> items, WishlistSummary summary, String symbol) {
    final open = items.where((i) => i.status != WishStatus.bought).length;
    return '$open to buy. Still wanted ${formatMoney(summary.wantMinor, symbol)}, '
        'planned ${formatMoney(summary.plannedMinor, symbol)}';
  }

  /// Rename or delete a category (its items stay, uncategorized).
  Future<void> _editCategory(WishCategory category) async {
    final actions = ref.read(wishlistActionsProvider);
    final result = await showKBottomSheet<String>(
      context: context,
      title: 'Edit category',
      child: _RenameSheet(initial: category.name),
    );
    if (result == null || !mounted) return;
    if (result == _RenameSheet.delete) {
      final ok = await showKConfirmationDialog(
        context,
        title: 'Delete "${category.name}"?',
        message: 'Its items stay on your list, without a category. You can restore it from the Recycle Bin.',
        confirmLabel: 'Delete',
        destructive: true,
      );
      if (ok) await actions.trashCategory(category.id);
      return;
    }
    try {
      await actions.renameCategory(category.id, result);
    } on WishlistValidationException {
      // An empty name changes nothing.
    }
  }
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.initial});

  /// Returned instead of a name when the person chooses Delete.
  static const delete = '\u0000delete';

  final String initial;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KTextField(label: 'Name', controller: _name, autofocus: true, maxLength: WishCategory.maxNameLength),
      const SizedBox(height: KSpacing.md),
      Row(
        children: [
          Expanded(
            child: KButton(
              label: 'Delete',
              glyph: KGlyphs.trash,
              variant: KButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop(_RenameSheet.delete),
            ),
          ),
          const SizedBox(width: KSpacing.md),
          Expanded(
            child: KButton(
              label: 'Save',
              expand: true,
              onPressed: () => Navigator.of(context).pop(_name.text),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Monthly budget and currency symbol.
Future<void> showWishBudgetSheet(BuildContext context, WishlistSettings current) => showKBottomSheet<void>(
  context: context,
  title: 'Monthly budget',
  subtitle: 'Bought this month plus planned items count against it.',
  child: _BudgetSheet(current: current),
);

class _BudgetSheet extends ConsumerStatefulWidget {
  const _BudgetSheet({required this.current});

  final WishlistSettings current;

  @override
  ConsumerState<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<_BudgetSheet> {
  late final _amount = TextEditingController(
    text: widget.current.budgetMinor == null ? '' : '${widget.current.budgetMinor! ~/ 100}',
  );
  late final _symbol = TextEditingController(text: widget.current.symbol);

  @override
  void dispose() {
    _amount.dispose();
    _symbol.dispose();
    super.dispose();
  }

  Future<void> _save({bool remove = false}) async {
    final navigator = Navigator.of(context);
    final settings = ref.read(wishlistSettingsProvider.notifier);
    await settings.setSymbol(_symbol.text);
    await settings.setBudget(remove ? null : parseMoney(_amount.text));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: KTextField(label: 'Currency', controller: _symbol, maxLength: 3),
          ),
          const SizedBox(width: KSpacing.md),
          Expanded(
            child: KTextField(
              label: 'Each month',
              controller: _amount,
              hint: 'e.g. 5000',
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            ),
          ),
        ],
      ),
      const SizedBox(height: KSpacing.md),
      Row(
        children: [
          if (widget.current.budgetMinor != null) ...[
            Expanded(
              child: KButton(
                label: 'No budget',
                variant: KButtonVariant.secondary,
                expand: true,
                onPressed: () => _save(remove: true),
              ),
            ),
            const SizedBox(width: KSpacing.md),
          ],
          Expanded(
            child: KButton(label: 'Save', expand: true, onPressed: _save),
          ),
        ],
      ),
    ],
  );
}
