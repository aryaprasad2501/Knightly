import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/knightly_themes.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../notifications/data/notification_gateway.dart';
import '../application/display_controllers.dart';
import '../application/theme_controller.dart';
import 'widgets/theme_option.dart';

/// Whether the first-run welcome may appear (tests switch it off).
final welcomeEnabledProvider = Provider<bool>((ref) => true);

/// Shows the welcome tour once, the first time Knightly opens. Public entry
/// point (app shell).
Future<void> maybeShowWelcome(BuildContext context, WidgetRef ref) async {
  if (!ref.read(welcomeEnabledProvider)) return;
  final seen = await ref.read(welcomeSeenProvider.future);
  if (seen || !context.mounted) return;
  await ref.read(welcomeSeenProvider.notifier).markSeen();
  if (!context.mounted) return;
  await showWelcomeTour(context);
}

/// The welcome tour: theme, the tabs, "+", your data, reminders. Skippable;
/// replayable from Settings. Public entry point.
Future<void> showWelcomeTour(BuildContext context) => showKBottomSheet<void>(
  context: context,
  title: 'Welcome to Knightly',
  subtitle: 'Own your night. Master your day.',
  child: const _Tour(),
);

class _Tour extends ConsumerStatefulWidget {
  const _Tour();

  @override
  ConsumerState<_Tour> createState() => _TourState();
}

class _TourState extends ConsumerState<_Tour> {
  static const _pages = 5;
  int _page = 0;
  bool? _remindersAllowed;

  void _close() => Navigator.of(context).pop();

  Future<void> _allowReminders() async {
    final allowed = await ref.read(notificationGatewayProvider).requestPermission();
    if (mounted) setState(() => _remindersAllowed = allowed);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    final last = _page == _pages - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Step ${_page + 1} of $_pages',
                style: text.labelMedium?.copyWith(color: p.textMuted),
              ),
            ),
            if (!last)
              Semantics(
                container: true,
                child: TextButton(
                  onPressed: _close,
                  child: Text('Skip', style: text.labelLarge?.copyWith(color: p.textSecondary)),
                ),
              ),
          ],
        ),
        const SizedBox(height: KSpacing.xs),
        Flexible(
          child: SingleChildScrollView(
            key: ValueKey(_page),
            child: switch (_page) {
              0 => const _ThemePage(),
              1 => const _TabsPage(),
              2 => const _AddPage(),
              3 => const _DataPage(),
              _ => _RemindersPage(allowed: _remindersAllowed, onAllow: _allowReminders),
            },
          ),
        ),
        const SizedBox(height: KSpacing.lg),
        Row(
          children: [
            if (_page > 0) ...[
              Expanded(
                child: KButton(
                  label: 'Back',
                  variant: KButtonVariant.secondary,
                  expand: true,
                  onPressed: () => setState(() => _page--),
                ),
              ),
              const SizedBox(width: KSpacing.md),
            ],
            Expanded(
              flex: 2,
              child: KButton(
                label: last ? 'Enter the night' : 'Next',
                expand: true,
                onPressed: last ? _close : () => setState(() => _page++),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One line of the tour with its icon.
class _Tip extends StatelessWidget {
  const _Tip(this.glyph, this.title, this.line);

  final KGlyphData glyph;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    return Padding(
      padding: const EdgeInsets.only(bottom: KSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KIcon(glyph, size: 20, color: p.accentStrong),
          const SizedBox(width: KSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: KSpacing.xxs),
                Text(line, style: text.bodyMedium?.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.line);

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: KSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: context.textStyles.titleMedium),
        const SizedBox(height: KSpacing.xs),
        Text(line, style: context.textStyles.bodyMedium?.copyWith(color: context.palette.textSecondary)),
      ],
    ),
  );
}

class _ThemePage extends ConsumerWidget {
  const _ThemePage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final text = context.textStyles;
    final active = ref.watch(activeThemeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(
          'Three nights. Choose yours.',
          'Each theme is its own world, not just a colour. Classic is the quiet one. Change any time.',
        ),
        for (final id in KnightlyThemeId.values) ...[
          ThemeOption(
            id: id,
            selected: id == active,
            onSelect: () => ref.read(themeControllerProvider.notifier).select(id),
          ),
          const SizedBox(height: KSpacing.sm),
        ],
        const SizedBox(height: KSpacing.xs),
        Container(
          padding: const EdgeInsets.all(KSpacing.md),
          decoration: ShapeDecoration(
            color: p.accent.withValues(alpha: 0.1),
            shape: context.style.panel(
              size: KRadius.md,
              side: BorderSide(color: p.accent.withValues(alpha: 0.4), width: KStroke.hairline),
            ),
          ),
          child: Text(
            'For the ladies: Shadow Cat was made with a certain poise in mind — graceful, quiet '
            'and unmistakably feline. Many will feel at home there. Dark Knight is steel and resolve. '
            'The night belongs to whoever claims it.',
            style: text.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
          ),
        ),
      ],
    );
  }
}

class _TabsPage extends StatelessWidget {
  const _TabsPage();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading(
        'Five places, one dock',
        'The dock at the bottom takes you around. Home sits in the middle.',
      ),
      const _Tip(
        KGlyphs.home,
        'Home',
        'Today at a glance: missions, habits, water, sleep and the day ahead.',
      ),
      const _Tip(
        KGlyphs.tasks,
        'Tasks',
        'Missions and checklists by day. Long-press one to drag it into order.',
      ),
      const _Tip(KGlyphs.calendar, 'Calendar', 'Events and everything scheduled, day by day.'),
      const _Tip(
        KGlyphs.track,
        'Track',
        'Habits, routines, water, sleep, workouts, food, Home care and your wishlist.',
      ),
      const _Tip(
        KGlyphs.chart,
        'Insights',
        'Everything you record, brought together: trends, streaks, records.',
      ),
      _Tip(
        context.byFamily(
          tactical: KGlyphs.gearTactical,
          feline: KGlyphs.gearFeline,
          classic: KGlyphs.settings,
        ),
        'Settings and search',
        'The gear at the top right of every tab opens Settings; the magnifier searches everything.',
      ),
    ],
  );
}

class _AddPage extends StatelessWidget {
  const _AddPage();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading('Add anything with +', 'You rarely need to look for where something goes.'),
      _Tip(
        KGlyphs.plus,
        'On Home',
        'The floating + opens a panel of everything you can add: a mission, an event, a drink, a night, '
            'a workout, a meal, a wishlist item. Drag it wherever suits your thumb.',
      ),
      _Tip(KGlyphs.edit, 'On other tabs', 'Each tab has its own add button for what it holds.'),
      _Tip(
        KGlyphs.trash,
        'Changed your mind?',
        'Swipe to delete, with Undo. Deleted things wait in the Recycle Bin.',
      ),
    ],
  );
}

class _DataPage extends StatelessWidget {
  const _DataPage();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(
        'Your data stays with you',
        'Knightly works fully offline. Nothing leaves this phone unless you choose.',
      ),
      _Tip(
        KGlyphs.backup,
        'Backup to a file',
        'Settings › Backup & restore saves everything to a file you keep.',
      ),
      _Tip(
        KGlyphs.shield,
        'Optional Google sync',
        'Sign in with Google at the top of Settings to keep a copy in your own account and get it back '
            'after a reinstall. Never required.',
      ),
      _Tip(KGlyphs.bolt, 'Older phone?', 'Turn on Low mode in Settings for lighter effects.'),
    ],
  );
}

class _RemindersPage extends StatelessWidget {
  const _RemindersPage({required this.allowed, required this.onAllow});

  final bool? allowed;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final muted = context.textStyles.bodySmall?.copyWith(color: context.palette.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(
          'Reminders, when you want them',
          'Knightly can remind you of missions, habits, water and bedtime. Settings › Notifications '
              'decides which ones.',
        ),
        KButton(
          label: allowed == true ? 'Reminders allowed' : 'Allow reminders',
          glyph: allowed == true ? KGlyphs.check : KGlyphs.bell,
          variant: KButtonVariant.outlined,
          expand: true,
          onPressed: allowed == true ? null : onAllow,
        ),
        if (allowed == false) ...[
          const SizedBox(height: KSpacing.sm),
          Text('Not allowed. You can turn it on later in Settings › Notifications.', style: muted),
        ],
        const SizedBox(height: KSpacing.md),
        Text(
          'You can see this tour again, or try Knightly with sample data, from Settings › Help.',
          style: muted,
        ),
      ],
    );
  }
}
