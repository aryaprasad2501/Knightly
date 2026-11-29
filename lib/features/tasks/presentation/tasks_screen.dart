import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/ambient/k_backdrop.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_empty_state.dart';
import '../../../core/design/components/k_icon_button.dart';
import '../../../core/design/components/k_loading_indicator.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/layout/k_page.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../application/tasks_providers.dart';
import '../domain/task_views.dart';
import 'task_ui_actions.dart';
import 'widgets/task_filter_bar.dart';
import 'widgets/task_tile.dart';

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(taskBoardProvider);
    final view = ref.watch(selectedTaskViewProvider);
    final projectId = ref.watch(effectiveProjectFilterProvider);
    final today = ref.watch(todayProvider);
    final search = ref.watch(taskSearchProvider);

    void compose() => composeMission(context, ref);

    final summary = ref.watch(missionSummaryProvider).value;
    final eyebrow = summary == null || summary.openToday == 0 ? 'Missions' : '${summary.openToday} due today';

    return KPage(
      eyebrow: eyebrow,
      title: context.byFamily(tactical: 'Case files', feline: 'Targets', classic: 'Tasks'),
      backdrop: KBackdrop.missions,
      actions: [
        if (search == null)
          KIconButton(
            glyph: KGlyphs.search,
            tooltip: 'Search missions',
            onPressed: () => ref.read(taskSearchProvider.notifier).open(),
          ),
      ],
      children: board.when(
        loading: () => const [
          Padding(
            padding: EdgeInsets.only(top: KSpacing.xxxl),
            child: Center(child: KLoadingIndicator()),
          ),
        ],
        error: (error, _) => [
          const KEmptyState(
            glyph: KGlyphs.alert,
            title: 'Missions could not be loaded',
            message: 'Something went wrong reading this device\'s storage. Restart Knightly to try again.',
          ),
        ],
        data: (board) {
          if (search != null) return [_SearchResults(board: board, query: search, today: today)];
          final sections = sectionsFor(
            view,
            open: board.open,
            done: board.done,
            today: today,
            projectId: projectId,
          );
          return [
            TaskFilterBar(board: board),
            const SizedBox(height: KSpacing.lg),
            if (sections.isEmpty)
              _EmptyView(view: view, hasAnyTasks: !board.isEmpty, onCompose: compose)
            else
              for (final section in sections) ...[
                KSectionHeader('${section.title} · ${section.tasks.length}'),
                if (section.reorderable && section.tasks.length > 1)
                  _ReorderableTasks(section: section, board: board, today: today)
                else
                  // One card per mission: the board reads as a stack of case files.
                  for (final task in section.tasks) ...[
                    KSurface(
                      padding: EdgeInsets.zero,
                      child: TaskTile(
                        task: task,
                        today: today,
                        projectName: board.projectName(task.projectId),
                        checks: board.checksOf(task.id),
                      ),
                    ),
                    const SizedBox(height: KSpacing.sm),
                  ],
                const SizedBox(height: KSpacing.lg),
              ],
            if (view == TaskView.done) _ShowOlder(loaded: board.done.length),
            if (sections.isNotEmpty) const _SwipeHint(),
          ];
        },
      ),
    );
  }
}

/// The search field and what matches it, in place of the usual views.
class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.board, required this.query, required this.today});

  final TaskBoard board;
  final String query;
  final CalendarDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Search covers every completed mission, not only the loaded ones.
    final done = ref.watch(allCompletedTasksProvider).value ?? board.done;
    final sections = searchTasks(
      query,
      open: board.open,
      done: done,
      checks: board.checks,
      projectName: board.projectName,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KTextField(
                label: 'Search missions',
                hint: 'Title, notes, checklist or project',
                glyph: KGlyphs.search,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: ref.read(taskSearchProvider.notifier).type,
              ),
            ),
            const SizedBox(width: KSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(top: KSpacing.lg),
              child: KIconButton(
                glyph: KGlyphs.close,
                tooltip: 'Close search',
                onPressed: () => ref.read(taskSearchProvider.notifier).close(),
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpacing.lg),
        if (query.trim().isEmpty)
          Text(
            'Type to search open and completed missions.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          )
        else if (sections.isEmpty)
          const KSurface(
            padding: EdgeInsets.fromLTRB(KSpacing.xl, KSpacing.xxl, KSpacing.xl, KSpacing.xl),
            child: KEmptyState(
              glyph: KGlyphs.search,
              title: 'No matching missions',
              message: 'Try fewer or different words.',
            ),
          )
        else
          for (final section in sections) ...[
            KSectionHeader('${section.title} · ${section.tasks.length}'),
            for (final task in section.tasks) ...[
              KSurface(
                padding: EdgeInsets.zero,
                child: TaskTile(
                  task: task,
                  today: today,
                  projectName: board.projectName(task.projectId),
                  checks: board.checksOf(task.id),
                ),
              ),
              const SizedBox(height: KSpacing.sm),
            ],
            const SizedBox(height: KSpacing.lg),
          ],
      ],
    );
  }
}

/// "Show older missions" under Done while more history exists.
class _ShowOlder extends ConsumerWidget {
  const _ShowOlder({required this.loaded});

  final int loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(completedCountProvider).value ?? loaded;
    if (total <= loaded) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: KSpacing.lg),
      child: Center(
        child: KButton(
          label: 'Show older missions (${total - loaded} more)',
          variant: KButtonVariant.secondary,
          size: KButtonSize.compact,
          onPressed: () => ref.read(doneLimitProvider.notifier).more(),
        ),
      ),
    );
  }
}

/// One day's missions, dragged into order with a long press (a swipe still
/// completes or deletes).
class _ReorderableTasks extends ConsumerWidget {
  const _ReorderableTasks({required this.section, required this.board, required this.today});

  final TaskSection section;
  final TaskBoard board;
  final CalendarDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = section.tasks;
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      // onReorderItem already adjusts [to] for the removed item.
      onReorderItem: (from, to) {
        final ids = [for (final t in tasks) t.id];
        ids.insert(to, ids.removeAt(from));
        ref.read(taskActionsProvider).reorder(ids);
      },
      children: [
        for (final (i, task) in tasks.indexed)
          ReorderableDelayedDragStartListener(
            key: ValueKey('order-${task.id}'),
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: KSpacing.sm),
              child: KSurface(
                padding: EdgeInsets.zero,
                child: TaskTile(
                  task: task,
                  today: today,
                  projectName: board.projectName(task.projectId),
                  checks: board.checksOf(task.id),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.view, required this.hasAnyTasks, required this.onCompose});

  final TaskView view;
  final bool hasAnyTasks;
  final VoidCallback onCompose;

  @override
  Widget build(BuildContext context) {
    final (KGlyphData glyph, String title, String message) = switch (view) {
      _ when !hasAnyTasks => (
        KGlyphs.flag,
        'No missions yet',
        'Capture what needs doing. Everything stays on this device.',
      ),
      TaskView.today => (
        KGlyphs.check,
        'Clear for today',
        'Nothing is due. Plan ahead or pick something from Anytime.',
      ),
      TaskView.upcoming => (
        KGlyphs.calendar,
        'Nothing scheduled',
        'Missions with a future date appear here.',
      ),
      TaskView.anytime => (
        KGlyphs.spark,
        'No undated missions',
        'Missions without a date wait here until you schedule them.',
      ),
      TaskView.done => (KGlyphs.check, 'Nothing completed yet', 'Completed missions are kept here.'),
    };

    return KSurface(
      padding: const EdgeInsets.fromLTRB(KSpacing.xl, KSpacing.xxl, KSpacing.xl, KSpacing.xl),
      child: KEmptyState(
        glyph: glyph,
        title: title,
        message: message,
        action: view == TaskView.done && hasAnyTasks
            ? null
            : KButton(label: 'New mission', glyph: KGlyphs.plus, onPressed: onCompose),
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Swipe right to complete · left to delete · long-press to move',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
