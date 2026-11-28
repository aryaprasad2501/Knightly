/// Where bug reports go. Set at build time so the address never sits in the
/// (public) source: `--dart-define=KNIGHTLY_BUG_EMAIL=you@example.com`.
/// Empty means "Report a bug" isn't set up in this build.
const bugReportEmail = String.fromEnvironment('KNIGHTLY_BUG_EMAIL');

/// The phone details a report includes (no personal data).
class DeviceDetails {
  const DeviceDetails({this.android, this.sdk, this.model});

  final String? android;
  final int? sdk;
  final String? model;
}

/// Subject and body of a bug report: the person's own words, then the app
/// and phone details needed to reproduce it. Never any of their records.
(String, String) bugReport({
  required String description,
  required String? appVersion,
  required DeviceDetails device,
  required String theme,
  required int modulesOn,
  required bool signedIn,
}) {
  final words = description.trim();
  final firstLine = words.split('\n').first;
  final subject =
      'Knightly bug: ${firstLine.isEmpty ? 'report' : (firstLine.length > 60 ? '${firstLine.substring(0, 60)}…' : firstLine)}';
  final body = [
    words.isEmpty ? '(What happened? What did you expect?)' : words,
    '',
    '— Details (added by Knightly) —',
    'App: ${appVersion ?? 'unknown'}',
    'Phone: ${device.model ?? 'unknown'}',
    'Android: ${device.android ?? '?'}${device.sdk == null ? '' : ' (API ${device.sdk})'}',
    'Theme: $theme',
    'Modules on: $modulesOn',
    'Cloud sync: ${signedIn ? 'signed in' : 'not used'}',
  ].join('\n');
  return (subject, body);
}
