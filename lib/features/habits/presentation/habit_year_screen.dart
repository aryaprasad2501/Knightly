import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_empty_state.dart';
import '../../../core/design/components/k_heatmap.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_stat_tile.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/layout/k_page.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../../core/time/clock.dart';
import '../application/habits_providers.dart';
import '../domain/habit.dart';
import '../domain/habit_heatmap.dart';
import '../domain/habit_stats.dart';

/// One habit's last year: a heatmap of every day, the share done, the best
/// month, its streaks and recent notes.
class HabitYearScreen extends ConsumerWidget {
  const HabitYearScreen({super.key, required this.habitId});

  final int habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final text = context.textStyles;
    final today = ref.watch(todayProvider);
    final stats = (ref.watch(habitStatsProvider).value ?? const <HabitStats>[])
        .where((s) => s.habit.id == habitId)
        .firstOrNull;
    final checkIns = ref.watch(habitCheckInsProvider).value ?? const <HabitCheckIn>[];
    if (stats == null) {
      return const KSubpage(
        title: 'Year view',
        children: [
          KEmptyState(
            glyph: KGlyphs.alert,
            title: 'Habit not found',
            message: 'It may have been archived or moved to the Recycle Bin.',
          ),
        ],
      );
    }
    final habit = stats.habit;
    final counts = {
      for (final c in checkIns)
        if (c.habitId == habitId) c.date: c.count,
    };
    final year = HabitYear.of(habit, counts, today);
    final notes = [
      for (final c in checkIns)
        if (c.habitId == habitId && c.note != null) c,
    ]..sort((a, b) => b.date.compareTo(a.date));
    final unit = stats.streakInWeeks ? 'weeks' : 'days';
    final rate = year.rate;

    return KSubpage(
      title: habit.name,
      children: [
        KSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('THE LAST YEAR', style: text.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 1.4)),
              const SizedBox(height: KSpacing.sm),
              KHeatmap(
                cells: year.grid.cells,
                firstDay: year.grid.firstMonday.startOfDay,
                semanticLabel: rate == null
                    ? 'Nothing to show yet'
                    : 'Done on ${year.done} of ${year.expected} expected days in the last year',
              ),
              const SizedBox(height: KSpacing.sm),
              const _Legend(),
            ],
          ),
        ),
        const SizedBox(height: KSpacing.lg),
        Row(
          children: [
            Expanded(
              child: KStatTile(
                label: 'Done',
                value: rate == null ? '—' : '${(rate * 100).round()}%',
                caption: rate == null ? 'No days yet' : '${year.done} of ${year.expected} days',
              ),
            ),
            const SizedBox(width: KSpacing.sm),
            Expanded(
              child: KStatTile(
                label: 'Streak',
                value: '${stats.currentStreak}',
                caption: 'best ${stats.bestStreak} $unit',
              ),
            ),
          ],
        ),
        const SizedBox(height: KSpacing.sm),
        KStatTile(
          label: 'Best month',
          value: year.best == null ? '—' : monthNames[year.best!.month - 1],
          caption: year.best == null
              ? 'Shows after a month of days'
              : '${(year.best!.rate * 100).round()}% done in ${year.best!.year}',
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: KSpacing.xl),
          KSectionHeader('Notes · ${notes.length}'),
          KSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in notes.take(20))
                  Padding(
                    padding: const EdgeInsets.only(bottom: KSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          MaterialLocalizations.of(context).formatMediumDate(c.date.startOfDay),
                          style: text.labelMedium?.copyWith(color: p.textMuted),
                        ),
                        Text(c.note!, style: text.bodyMedium),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = context.textStyles.bodySmall?.copyWith(color: p.textMuted);
    Widget swatch(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 10,
          child: DecoratedBox(
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(width: KSpacing.xxs),
        Text(label, style: style),
      ],
    );
    return Wrap(
      spacing: KSpacing.md,
      runSpacing: KSpacing.xxs,
      children: [
        swatch(p.accentStrong, 'Done'),
        swatch(Color.lerp(p.accentMuted, p.accentStrong, 0.4)!, 'Part'),
        swatch(p.outline.withValues(alpha: 0.9), 'Missed'),
        swatch(p.outline.withValues(alpha: 0.35), 'Rest'),
      ],
    );
  }
}
