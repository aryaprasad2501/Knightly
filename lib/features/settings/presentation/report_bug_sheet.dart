import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_button.dart';
import '../../../core/design/components/k_card.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../../core/modules/app_module.dart';
import '../../account/application/account_providers.dart';
import '../application/display_controllers.dart';
import '../application/theme_controller.dart';
import '../data/support_channel.dart';
import '../domain/bug_report.dart';

/// Settings › Report a bug. Signed in with Google, the report is sent from
/// inside Knightly; otherwise your mail app opens with it filled in and you
/// press Send.
Future<void> showReportBugSheet(BuildContext context, {required bool signedIn}) => showKBottomSheet<void>(
  context: context,
  title: 'Report a bug',
  subtitle: signedIn
      ? 'Sent from Knightly with your account email, so the developer can reply.'
      : 'Your mail app opens with this filled in; nothing is sent until you press Send.',
  child: const _ReportBug(),
);

/// The "Report a bug" row, used by Settings and Help: sends from the app when
/// signed in, else through the mail app when an address is built in.
class ReportBugCard extends ConsumerWidget {
  const ReportBugCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(accountProvider).value != null;
    return KCard(
      glyph: KGlyphs.alert,
      title: 'Report a bug',
      subtitle: signedIn
          ? 'Send it from here, straight to the developer'
          : bugReportEmail.isEmpty
          ? 'Sign in with Google (top of Settings) to send reports from here'
          : 'Opens your mail app with the details filled in',
      trailing: KIcon(KGlyphs.chevronRight, size: 20, color: context.palette.textMuted),
      onTap: signedIn || bugReportEmail.isNotEmpty
          ? () => showReportBugSheet(context, signedIn: signedIn)
          : null,
    );
  }
}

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
    final navigator = Navigator.of(context);
    final (subject, body) = await _report();
    final user = ref.read(accountProvider).value;
    final messenger = ScaffoldMessenger.of(context);
    if (user != null) {
      try {
        await ref
            .read(bugReporterProvider)
            .send(uid: user.uid, email: user.email, subject: subject, body: body);
        if (!mounted) return;
        navigator.pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Report sent. Thank you!')));
      } on Object {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _problem = bugReportEmail.isEmpty
              ? "It couldn't be sent. Check the internet connection and try again."
              : "It couldn't be sent from here. Check the connection, or send it by email instead.";
          _offerMail = bugReportEmail.isNotEmpty;
        });
      }
      return;
    }
    await _sendByMail(subject, body);
  }

  bool _offerMail = false;

  Future<void> _sendByMail([String? subject, String? body]) async {
    final navigator = Navigator.of(context);
    if (subject == null || body == null) {
      (subject, body) = await _report();
    }
    final opened = await ref
        .read(supportChannelProvider)
        .email(to: bugReportEmail, subject: subject, body: body);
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

  Future<(String, String)> _report() async => bugReport(
    description: _what.text,
    appVersion: ref.read(appVersionProvider).value,
    device: await ref.read(supportChannelProvider).deviceDetails(),
    theme: ref.read(activeThemeProvider).name,
    modulesOn: ref.read(enabledModulesProvider).length,
    signedIn: ref.read(accountProvider).value != null,
  );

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
        KButton(
          label: ref.watch(accountProvider).value != null ? 'Send report' : 'Open mail app',
          expand: true,
          loading: _busy,
          onPressed: _send,
        ),
        if (_offerMail) ...[
          const SizedBox(height: KSpacing.sm),
          KButton(
            label: 'Send by email instead',
            variant: KButtonVariant.secondary,
            expand: true,
            onPressed: () => _sendByMail(),
          ),
        ],
      ],
    );
  }
}
