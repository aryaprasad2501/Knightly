import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/design/components/k_art_header.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_divider.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/wishlist_providers.dart';
import '../domain/wishlist.dart';
import 'wish_item_editor.dart';
import 'wish_widgets.dart';

/// The wishlist on the Track tab: this month's budget and the next things
/// to buy. Public entry point for Track.
class WishlistSection extends ConsumerWidget {
  const WishlistSection({super.key});

  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final text = context.textStyles;
    final items = ref.watch(wishItemsProvider).value ?? const <WishItem>[];
    final summary = ref.watch(wishlistSummaryProvider).value;
    final symbol = ref.watch(wishlistSettingsProvider).value?.symbol ?? '₹';
    final open = items.where((i) => i.status != WishStatus.bought).toList()
      // Planned first, then the rest; newest first within each.
      ..sort((a, b) => b.status.storageValue.compareTo(a.status.storageValue));
    void openList() => context.push(AppRoutes.wishlist);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KSectionHeader('Wishlist', actionLabel: 'Open list', onAction: openList),
        KSurface(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KArtHeader(
                image: AssetImage(
                  context.byStyle('assets/panels/dk_wishlist.webp', 'assets/panels/sc_wishlist.webp'),
                ),
                height: 170,
                onTap: openList,
                actionLabel: 'Open list',
                child: Semantics(
                  container: true,
                  label: 'Wishlist: ${open.isEmpty ? 'nothing to buy' : '${open.length} to buy'}',
                  excludeSemantics: true,
                  child: Text(
                    open.isEmpty ? 'Nothing to buy' : '${open.length} to buy',
                    style: context.numerals.large,
                  ),
                ),
              ),
              if (summary != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpacing.lg, KSpacing.md, KSpacing.lg, KSpacing.sm),
                  child: WishBudgetBar(summary: summary, symbol: symbol),
                ),
              for (final (i, item) in open.take(_shown).indexed) ...[
                if (i > 0) const KDivider(indent: KSpacing.lg, spacing: 0),
                WishItemTile(key: ValueKey(item.id), item: item, symbol: symbol),
              ],
              if (open.length > _shown)
                Padding(
                  padding: const EdgeInsets.only(top: KSpacing.xs),
                  child: Center(
                    child: Text(
                      '${open.length - _shown} more on the list',
                      style: text.bodySmall?.copyWith(color: p.textMuted),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(KSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: KButton(
                        label: 'Open list',
                        variant: KButtonVariant.secondary,
                        size: KButtonSize.compact,
                        expand: true,
                        onPressed: openList,
                      ),
                    ),
                    const SizedBox(width: KSpacing.sm),
                    Expanded(
                      child: KButton(
                        label: 'Add item',
                        glyph: KGlyphs.plus,
                        size: KButtonSize.compact,
                        expand: true,
                        onPressed: () => showWishItemEditor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
