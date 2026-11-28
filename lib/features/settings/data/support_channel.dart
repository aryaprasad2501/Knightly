import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bug_report.dart';

/// The Android side of "Report a bug" (MainActivity, "knightly/support").
class SupportChannel {
  const SupportChannel();

  static const _channel = MethodChannel('knightly/support');

  Future<DeviceDetails> deviceDetails() async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('deviceInfo') ?? const {};
      return DeviceDetails(
        android: m['android'] as String?,
        sdk: m['sdk'] as int?,
        model: m['model'] as String?,
      );
    } on Object {
      return const DeviceDetails();
    }
  }

  /// Opens the mail app with the report filled in; false when the phone has
  /// no mail app.
  Future<bool> email({required String to, required String subject, required String body}) async {
    try {
      return await _channel.invokeMethod<bool>('email', {'to': to, 'subject': subject, 'body': body}) ??
          false;
    } on Object {
      return false;
    }
  }
}

/// Tests replace it with a fake.
final supportChannelProvider = Provider<SupportChannel>((ref) => const SupportChannel());
