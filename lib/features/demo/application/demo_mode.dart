import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether this app instance is the demo (sample data in a temporary
/// database). The app root overrides it; the real app is never the demo.
final demoActiveProvider = Provider<bool>((ref) => false);

/// Starts and ends Demo mode. The app root provides it; null where demo is
/// not offered (widget tests that pump the app without the root).
abstract interface class DemoSwitch {
  /// Opens the app on a fresh temporary database filled with sample data.
  /// The real database is closed meanwhile and never touched.
  Future<void> enter();

  /// Throws the samples away and reopens your own data.
  Future<void> leave();
}

final demoSwitchProvider = Provider<DemoSwitch?>((ref) => null);
