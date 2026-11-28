import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/design/components/k_card.dart';
import '../../../core/design/components/k_empty_state.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/components/k_icon_button.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../calendar/presentation/event_editor_sheet.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_editor_sheet.dart';
import '../../home_care/domain/care.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_editor_sheet.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_editor_sheet.dart';
import '../../wishlist/domain/wishlist.dart';
import '../../wishlist/presentation/wish_item_editor.dart';
import '../application/search_providers.dart';
import '../domain/search.dart';

/// Search everything: missions (with notes and checklists), habits (with
/// check-in notes), events, routines (with steps), Home care jobs, foods and
/// workout templates. Opened from the search button beside Settings.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _query = TextEditingController(text: ref.read(searchQueryProvider));

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static KGlyphData _glyph(SearchKind kind) => switch (kind) {
    SearchKind.mission => KGlyphs.tasks,
    SearchKind.habit => KGlyphs.habit,
    SearchKind.event => KGlyphs.calendar,
    SearchKind.routine => KGlyphs.routine,
    SearchKind.careJob => KGlyphs.home,
    SearchKind.food => KGlyphs.leaf,
    SearchKind.workoutTemplate => KGlyphs.dumbbell,
    SearchKind.wish => KGlyphs.spark,
  };

  void _open(BuildContext context, SearchHit hit) {
    switch (hit.item.source) {
      case final Task t:
        showTaskEditor(context, task: t);
      case final Habit h:
        showHabitEditor(context, habit: h);
      case final CalendarEvent e:
        showEventEditor(context, event: e);
      case final Routine r:
        showRoutineEditor(context, routine: r);
      case final WishItem w:
        showWishItemEditor(context, item: w);
      case final CareJob j:
        context.push(AppRoutes.careJobFor(j.id));
      case _ when hit.item.kind == SearchKind.food:
        context.push(AppRoutes.myFoods);
      case _:
        context.go(AppRoutes.track);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);
    final count = results.values.fold(0, (n, l) => n + l.length);

    // A see-through layer over the page you came from: only the search bar
    // and the results, with the page dimmed behind (no blur: 60 fps rule).
    return Scaffold(
      backgroundColor: p.canvas.withValues(alpha: 0.93),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(KSpacing.gutter, KSpacing.md, KSpacing.sm, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: KTextField(
                      label: 'Search everything',
                      hint: 'Missions, habits, events, routines, notes…',
                      glyph: KGlyphs.search,
                      autofocus: true,
                      controller: _query,
                      textInputAction: TextInputAction.search,
                      onChanged: ref.read(searchQueryProvider.notifier).set,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: KSpacing.lg),
                    child: KIconButton(
                      glyph: KGlyphs.close,
                      tooltip: 'Close search',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KSpacing.gutter,
                  KSpacing.md,
                  KSpacing.gutter,
                  KSpacing.xxl,
                ),
                children: [
                  const SizedBox(height: KSpacing.lg),
                  if (query.trim().isEmpty)
                    KSurface(
                      child: Text(
                        'Search looks in titles, notes, checklists, routine steps and habit notes, in every '
                        'module that is on.',
                        style: text.bodySmall?.copyWith(color: p.textSecondary),
                      ),
                    )
                  else if (count == 0)
                    const KSurface(
                      child: KEmptyState(
                        glyph: KGlyphs.search,
                        title: 'Nothing found',
                        message: 'Try fewer or different words.',
                      ),
                    )
                  else
                    for (final MapEntry(key: kind, value: hits) in results.entries) ...[
                      KSectionHeader('${kind.label} · ${hits.length}'),
                      for (final hit in hits) ...[
                        KCard(
                          glyph: _glyph(kind),
                          title: hit.item.title,
                          subtitle: hit.matchedIn != null
                              ? '“${hit.matchedIn!.length > 80 ? '${hit.matchedIn!.substring(0, 80)}…' : hit.matchedIn}”'
                              : (hit.item.detail.isEmpty ? null : hit.item.detail),
                          onTap: () => _open(context, hit),
                        ),
                        const SizedBox(height: KSpacing.sm),
                      ],
                      const SizedBox(height: KSpacing.lg),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
