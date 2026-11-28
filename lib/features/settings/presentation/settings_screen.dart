import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'welcome_sheet.dart';
import '../../../app/router/app_routes.dart';
import '../domain/bug_report.dart';
import 'report_bug_sheet.dart';
import '../../account/application/account_providers.dart';
import '../../../core/design/ambient/k_backdrop.dart';
import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_card.dart';
import '../../../core/design/components/k_surface.dart';
import '../../../core/design/components/k_chip.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_toggle.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/layout/k_page.dart';
import '../../../core/design/theme/knightly_themes.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../../core/modules/app_module.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../recycle_bin/application/recycle_bin_providers.dart';
import '../application/display_controllers.dart';
import '../application/live_backdrop_controller.dart';
import '../application/theme_controller.dart';
import 'widgets/theme_option.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeThemeProvider);
    final live = ref.watch(liveBackdropProvider);
    final low = ref.watch(lowModeProvider);
    final still = ref.watch(reduceMotionProvider);
    final binCount = ref.watch(binItemsProvider).value?.length ?? 0;
    final modulesOn = ref.watch(enabledModulesProvider);
    final remindersOn = ref.watch(remindersEnabledProvider).value ?? true;
    final chevron = KIcon(KGlyphs.chevronRight, size: 20, color: context.palette.textMuted);

    return KPage(
      eyebrow: 'Configuration',
      title: context.byStyle('Gear room', 'Wardrobe'),
      backdrop: KBackdrop.settings,
      children: [
        // Optional Google account (cloud copy of everything).
        KCard(
          glyph: KGlyphs.shield,
          title: switch (ref.watch(accountProvider).value) {
            null => 'Continue with Google',
            final user => user.email,
          },
          subtitle: ref.watch(accountProvider).value == null
              ? 'Optional: keep your data safe in your Google account, on every phone'
              : 'Account & sync',
          trailing: chevron,
          onTap: () => context.push(AppRoutes.account),
        ),
        const SizedBox(height: KSpacing.xl),
        KSectionHeader(context.byStyle('Suit', 'Look')),
        for (final id in KnightlyThemeId.values) ...[
          ThemeOption(id: id, selected: id == active, onSelect: () => _select(context, ref, id)),
          const SizedBox(height: KSpacing.md),
        ],
        const SizedBox(height: KSpacing.xl),
        const KSectionHeader('Systems'),
        KCard(
          glyph: KGlyphs.spark,
          title: 'Live backdrop',
          subtitle: live
              ? 'Backgrounds and the Home greeting move. Turn off to save battery.'
              : 'Backgrounds and the Home greeting stay still.',
          // The whole row flips the switch, not just the knob.
          onTap: () => _setLive(context, ref, !live),
          trailing: KToggle(
            value: live,
            semanticLabel: 'Live backdrop',
            onChanged: (on) => _setLive(context, ref, on),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.home,
          title: 'Dock style',
          subtitle: ref.watch(dockModeProvider).value?.label ?? DockMode.reactor.label,
          trailing: chevron,
          onTap: () => showKBottomSheet<void>(
            context: context,
            title: 'Dock style',
            subtitle: 'The tab bar at the bottom. Home stays in the middle.',
            child: Consumer(
              builder: (context, ref, _) {
                final mode = ref.watch(dockModeProvider).value ?? DockMode.reactor;
                return Wrap(
                  spacing: KSpacing.sm,
                  runSpacing: KSpacing.sm,
                  children: [
                    for (final m in DockMode.values)
                      KChip(
                        label: m.label,
                        selected: m == mode,
                        onSelected: (_) => ref.read(dockModeProvider.notifier).set(m),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.progress,
          title: 'Home-screen widget',
          subtitle: () {
            final (a, b) = ref.watch(widgetLinesProvider).value ?? (WidgetLine.water, WidgetLine.nextMission);
            return 'Knightly · Today shows ${a.label.toLowerCase()} and ${b.label.toLowerCase()}';
          }(),
          trailing: chevron,
          onTap: () => showKBottomSheet<void>(
            context: context,
            title: 'Home-screen widget',
            subtitle:
                'Choose the two lines under the progress on "Knightly · Today". The small widgets '
                '(Missions, Habits, Water, Next event) can be added on their own.',
            child: Consumer(
              builder: (context, ref, _) {
                final (a, b) =
                    ref.watch(widgetLinesProvider).value ?? (WidgetLine.water, WidgetLine.nextMission);
                Widget row(String title, WidgetLine value, void Function(WidgetLine) pick) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.textStyles.labelMedium),
                    const SizedBox(height: KSpacing.xs),
                    Wrap(
                      spacing: KSpacing.sm,
                      runSpacing: KSpacing.sm,
                      children: [
                        for (final l in WidgetLine.values)
                          KChip(label: l.label, selected: l == value, onSelected: (_) => pick(l)),
                      ],
                    ),
                  ],
                );
                final widgetLines = ref.read(widgetLinesProvider.notifier);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    row('First line', a, (l) => widgetLines.set(first: l)),
                    const SizedBox(height: KSpacing.lg),
                    row('Second line', b, (l) => widgetLines.set(second: l)),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.bell,
          title: 'Sounds',
          subtitle: ref.watch(soundsProvider)
              ? "Soft clicks for tabs, done and switches — in each theme's own voice."
              : 'Off. Knightly stays silent.',
          onTap: () =>
              _setSwitch(context, ref.read(soundsControllerProvider.notifier).set, !ref.read(soundsProvider)),
          trailing: KToggle(
            value: ref.watch(soundsProvider),
            semanticLabel: 'Sounds',
            onChanged: (on) => _setSwitch(context, ref.read(soundsControllerProvider.notifier).set, on),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.bolt,
          title: 'Low mode',
          subtitle: low
              ? 'On · lighter effects for older phones. Everything still works.'
              : 'Full effects. Turn on if screens feel slow on an older phone.',
          onTap: () => _setSwitch(context, ref.read(lowModeControllerProvider.notifier).set, !low),
          trailing: KToggle(
            value: low,
            semanticLabel: 'Low mode',
            onChanged: (on) => _setSwitch(context, ref.read(lowModeControllerProvider.notifier).set, on),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.moon,
          title: 'Reduce motion',
          subtitle: still
              ? 'On · no intros, entrances or moving backgrounds.'
              : 'Intros, entrances and moving backgrounds play.',
          onTap: () => _setSwitch(context, ref.read(reduceMotionControllerProvider.notifier).set, !still),
          trailing: KToggle(
            value: still,
            semanticLabel: 'Reduce motion',
            onChanged: (on) => _setSwitch(context, ref.read(reduceMotionControllerProvider.notifier).set, on),
          ),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.bell,
          title: 'Notifications',
          subtitle: remindersOn ? 'Reminders on · permission, timing and what is coming up' : 'Reminders off',
          trailing: chevron,
          onTap: () => context.push(AppRoutes.notifications),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.pin,
          title: 'Places',
          subtitle: 'Home, office and more · a reminder when you arrive',
          trailing: chevron,
          onTap: () => context.push(AppRoutes.places),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.settings,
          title: 'Modules',
          subtitle: '${modulesOn.length} of ${AppModule.values.length} on · switch off what you do not use',
          trailing: chevron,
          onTap: () => context.push(AppRoutes.modules),
        ),
        const SizedBox(height: KSpacing.xl),
        const KSectionHeader('Data'),
        KCard(
          glyph: KGlyphs.backup,
          title: 'Backup & restore',
          subtitle: 'Save all your data to a file, or bring it back from one',
          trailing: chevron,
          onTap: () => context.push(AppRoutes.backup),
        ),
        const SizedBox(height: KSpacing.md),
        KCard(
          glyph: KGlyphs.trash,
          title: 'Recycle Bin',
          subtitle: switch (binCount) {
            0 => 'Empty',
            1 => '1 deleted item · restore or delete for good',
            _ => '$binCount deleted items · restore or delete for good',
          },
          trailing: chevron,
          onTap: () => context.push(AppRoutes.recycleBin),
        ),
        const SizedBox(height: KSpacing.xl),
        KSectionHeader(context.byStyle('Intel', 'About')),
        KCard(
          glyph: KGlyphs.info,
          title: 'Welcome tour',
          subtitle: 'The five short steps from the first start: themes, tabs, +, your data, reminders',
          trailing: chevron,
          onTap: () => showWelcomeTour(context),
        ),
        const SizedBox(height: KSpacing.md),
        () {
          final signedIn = ref.watch(accountProvider).value != null;
          return KCard(
            glyph: KGlyphs.alert,
            title: 'Report a bug',
            subtitle: signedIn
                ? 'Send it from here, straight to the developer'
                : bugReportEmail.isEmpty
                ? 'Sign in with Google (top of Settings) to send reports from here'
                : 'Opens your mail app with the details filled in',
            trailing: chevron,
            onTap: signedIn || bugReportEmail.isNotEmpty
                ? () => showReportBugSheet(context, signedIn: signedIn)
                : null,
          );
        }(),
        const SizedBox(height: KSpacing.md),
        KSurface(
          child: Column(
            children: [
              Text('Knightly', style: context.textStyles.titleLarge),
              const SizedBox(height: KSpacing.xxs),
              Text(
                'Own Your Night. Master Your Day.',
                textAlign: TextAlign.center,
                style: context.textStyles.bodySmall?.copyWith(color: context.palette.textMuted),
              ),
              const SizedBox(height: KSpacing.md),
              Text(
                'Made by Arya',
                style: context.textStyles.titleSmall?.copyWith(color: context.palette.accentStrong),
              ),
              const SizedBox(height: KSpacing.xxs),
              Text(
                'Version ${ref.watch(appVersionProvider).value ?? '—'}',
                style: context.textStyles.bodySmall?.copyWith(color: context.palette.textMuted),
              ),
            ],
          ),
        ),
        Center(
          child: TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Knightly',
              applicationVersion: ref.read(appVersionProvider).value,
              useRootNavigator: true,
            ),
            child: Text(
              'Licences',
              style: context.textStyles.bodySmall?.copyWith(color: context.palette.textMuted),
            ),
          ),
        ),
        // Compile-time constant: this section is stripped from release builds.
        if (kDebugMode) ...[
          const SizedBox(height: KSpacing.xl),
          const KSectionHeader('Developer'),
          KCard(
            glyph: KGlyphs.bolt,
            title: 'Build status',
            subtitle: 'Foundation checklist and runtime info',
            trailing: chevron,
            onTap: () => context.push(AppRoutes.devBuildStatus),
          ),
          const SizedBox(height: KSpacing.md),
          KCard(
            glyph: KGlyphs.spark,
            title: 'Component gallery',
            subtitle: 'Every design-system component in both themes',
            trailing: chevron,
            onTap: () => context.push(AppRoutes.devGallery),
          ),
        ],
      ],
    );
  }

  Future<void> _setSwitch(BuildContext context, Future<void> Function(bool) set, bool on) async {
    try {
      await set(on);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save the setting. Please try again.')));
    }
  }

  Future<void> _setLive(BuildContext context, WidgetRef ref, bool on) async {
    try {
      await ref.read(liveBackdropControllerProvider.notifier).set(on);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save the setting. Please try again.')));
    }
  }

  Future<void> _select(BuildContext context, WidgetRef ref, KnightlyThemeId id) async {
    try {
      await ref.read(themeControllerProvider.notifier).select(id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save theme. Please try again.')));
    }
  }
}
