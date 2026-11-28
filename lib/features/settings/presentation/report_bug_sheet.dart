import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../../core/modules/app_module.dart';
import '../../account/application/account_providers.dart';
import '../application/display_controllers.dart';
import '../application/theme_controller.dart';
import '../data/support_channel.dart';
import '../domain/bug_report.dart';

/// Settings › Report a bug: describe it, then Knightly opens your mail app
/// with the report and the app/phone details filled in. You press Send.
Future<void> showReportBugSheet(BuildContext context) => showKBottomSheet<void>(
  context: context,
  title: 'Report a bug',
  subtitle: 'Your mail app opens with this filled in; nothing is sent until you press Send.',
  child: const _ReportBug(),
);

class _ReportBug extends ConsumerStatefulWidget {
  const _ReportBug();

  @override
  ConsumerState<_ReportBug> createState() => _ReportBugState();
}

class _ReportBugState extends ConsumerState<_ReportBug> {
  final _what = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _what.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final support = ref.read(supportChannelProvider);
    final navigator = Navigator.of(context);
    final (subject, body) = bugReport(
      description: _what.text,
      appVersion: ref.read(appVersionProvider).value,
      device: await support.deviceDetails(),
      theme: ref.read(activeThemeProvider).name,
      modulesOn: ref.read(enabledModulesProvider).length,
      signedIn: ref.read(accountProvider).value != null,
    );
    final opened = await support.email(to: bugReportEmail, subject: subject, body: body);
    if (!mounted) return;
    if (opened) {
      navigator.pop();
    } else {
      setState(() {
        _busy = false;
        _problem = 'No mail app was found on this phone.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        KTextField(
          label: 'What happened?',
          controller: _what,
          hint: 'What you did, what you expected, what you saw',
          autofocus: true,
          maxLines: 5,
          maxLength: 2000,
        ),
        const SizedBox(height: KSpacing.xs),
        Text(
          'Also included: app version, phone model, Android version, theme, and whether sync is on. '
          'None of your missions, habits or other records.',
          style: text.bodySmall?.copyWith(color: p.textMuted),
        ),
        if (_problem != null) ...[
          const SizedBox(height: KSpacing.sm),
          Text(_problem!, style: text.bodySmall?.copyWith(color: p.warning)),
        ],
        const SizedBox(height: KSpacing.md),
        KButton(label: 'Open mail app', expand: true, loading: _busy, onPressed: _send),
      ],
    );
  }
}
