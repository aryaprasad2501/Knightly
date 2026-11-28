import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_chip.dart';
import '../../../core/design/components/k_dropdown.dart';
import '../../../core/design/components/k_icon_button.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/wishlist_providers.dart';
import '../data/wishlist_repository.dart';
import '../domain/wishlist.dart';

/// Adds a wishlist item (when [item] is null) or edits one. Public entry
/// point: Home's "+" panel uses it.
Future<void> showWishItemEditor(BuildContext context, {WishItem? item, int? categoryId}) =>
    showKBottomSheet<void>(
      context: context,
      title: item == null ? 'New item' : 'Edit item',
      child: _Editor(item: item, categoryId: categoryId),
    );

/// Asks for a category name; returns the new category's id.
Future<int?> showNewWishCategory(BuildContext context, WidgetRef ref) async {
  final name = await showKBottomSheet<String>(
    context: context,
    title: 'New category',
    child: const _NameSheet(),
  );
  if (name == null || name.trim().isEmpty) return null;
  try {
    return await ref.read(wishlistActionsProvider).createCategory(name);
  } on WishlistValidationException {
    return null;
  }
}

class _NameSheet extends StatefulWidget {
  const _NameSheet();

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  final _name = TextEditingController();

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
      KTextField(
        label: 'Name',
        controller: _name,
        hint: 'e.g. Kitchen, Gifts, Tech',
        autofocus: true,
        maxLength: WishCategory.maxNameLength,
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      const SizedBox(height: KSpacing.md),
      KButton(label: 'Add category', expand: true, onPressed: () => Navigator.of(context).pop(_name.text)),
    ],
  );
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({this.item, this.categoryId});

  final WishItem? item;
  final int? categoryId;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  static const _none = 0;
  static const _newCategory = -1;

  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _price = TextEditingController(
    text: widget.item?.priceMinor == null ? '' : _plain(widget.item!.priceMinor!),
  );
  late final _notes = TextEditingController(text: widget.item?.notes ?? '');
  late final _link = TextEditingController(text: widget.item?.link ?? '');
  late int _quantity = widget.item?.quantity ?? 1;
  late int _categoryId = widget.item?.categoryId ?? widget.categoryId ?? _none;
  late WishStatus _status = widget.item?.status ?? WishStatus.want;
  String? _error;
  bool _saving = false;

  bool get _isNew => widget.item == null;

  static String _plain(int minor) => minor % 100 == 0 ? '${minor ~/ 100}' : (minor / 100).toStringAsFixed(2);

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _notes.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = parseMoney(_price.text);
    if (_price.text.trim().isNotEmpty && price == null) {
      return setState(() => _error = 'That price looks wrong.');
    }
    final draft = WishItemDraft(
      name: _name.text,
      categoryId: _categoryId == _none ? null : _categoryId,
      quantity: _quantity,
      priceMinor: price,
      status: _status,
      notes: _notes.text,
      link: _link.text,
    );
    final problem = draft.validate();
    if (problem != null) return setState(() => _error = problem);
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final actions = ref.read(wishlistActionsProvider);
    try {
      if (_isNew) {
        await actions.create(draft);
      } else {
        await actions.update(widget.item!.id, draft);
      }
      navigator.pop();
    } on WishlistValidationException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(wishlistActionsProvider);
    final item = widget.item!;
    await actions.trash(item.id);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} moved to Recycle Bin'),
          action: SnackBarAction(label: 'Undo', onPressed: () => actions.restore(item.id)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final symbol = ref.watch(wishlistSettingsProvider).value?.symbol ?? '₹';
    final categories = ref.watch(wishCategoriesProvider).value ?? const <WishCategory>[];

    Widget label(String value) => Padding(
      padding: const EdgeInsets.only(top: KSpacing.lg, bottom: KSpacing.xs),
      child: Text(value, style: text.labelMedium),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                KTextField(
                  label: 'Item',
                  controller: _name,
                  hint: 'What do you want to buy?',
                  autofocus: _isNew,
                  errorText: _error,
                  maxLength: WishItemDraft.maxNameLength,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                ),
                const SizedBox(height: KSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: KTextField(
                        label: 'Price each ($symbol)',
                        controller: _price,
                        hint: 'Optional',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      ),
                    ),
                    const SizedBox(width: KSpacing.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Quantity', style: text.labelMedium),
                        const SizedBox(height: KSpacing.sm),
                        Row(
                          children: [
                            KIconButton(
                              glyph: KGlyphs.minus,
                              tooltip: 'One fewer',
                              onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                            ),
                            SizedBox(
                              width: 32,
                              child: Text('$_quantity', textAlign: TextAlign.center, style: text.titleMedium),
                            ),
                            KIconButton(
                              glyph: KGlyphs.plus,
                              tooltip: 'One more',
                              onPressed: _quantity < WishItemDraft.maxQuantity
                                  ? () => setState(() => _quantity++)
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                label('Status'),
                Wrap(
                  spacing: KSpacing.sm,
                  children: [
                    for (final s in WishStatus.values)
                      KChip(
                        label: s.label,
                        selected: _status == s,
                        onSelected: (_) => setState(() => _status = s),
                      ),
                  ],
                ),
                const SizedBox(height: KSpacing.lg),
                KDropdown<int>(
                  label: 'Category',
                  value: _categoryId,
                  sheetTitle: 'Choose a category',
                  onChanged: (value) async {
                    if (value != _newCategory) return setState(() => _categoryId = value);
                    final id = await showNewWishCategory(context, ref);
                    if (id != null && mounted) setState(() => _categoryId = id);
                  },
                  options: [
                    const KDropdownOption(value: _none, label: 'No category'),
                    for (final c in categories)
                      KDropdownOption(value: c.id, label: c.name, glyph: KGlyphs.folder),
                    const KDropdownOption(value: _newCategory, label: 'New category…', glyph: KGlyphs.plus),
                  ],
                ),
                const SizedBox(height: KSpacing.sm),
                KTextField(
                  label: 'Link (optional)',
                  controller: _link,
                  hint: 'https://…',
                  keyboardType: TextInputType.url,
                  textCapitalization: TextCapitalization.none,
                ),
                const SizedBox(height: KSpacing.sm),
                KTextField(
                  label: 'Notes',
                  controller: _notes,
                  hint: 'Size, colour, where to buy…',
                  maxLines: 2,
                  maxLength: WishItemDraft.maxNotesLength,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        Row(
          children: [
            if (!_isNew) ...[
              Expanded(
                child: KButton(
                  label: 'Delete',
                  glyph: KGlyphs.trash,
                  variant: KButtonVariant.secondary,
                  expand: true,
                  onPressed: _saving ? null : _delete,
                ),
              ),
              const SizedBox(width: KSpacing.md),
            ],
            Expanded(
              child: KButton(
                label: _isNew ? 'Add item' : 'Save',
                expand: true,
                loading: _saving,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
