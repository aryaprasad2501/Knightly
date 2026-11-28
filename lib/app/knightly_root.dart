import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../core/design/brand/k_boot_sequence.dart';
import '../core/time/clock.dart';
import '../features/account/application/account_providers.dart';
import '../features/account/application/sync_controller.dart';
import '../features/account/data/account_service.dart';
import '../features/demo/application/demo_mode.dart';
import '../features/demo/data/demo_seed.dart';
import '../features/notifications/data/notification_gateway.dart';
import '../features/places/application/places_providers.dart';
import '../features/places/domain/place.dart';
import '../features/settings/application/theme_controller.dart';
import '../features/settings/presentation/welcome_sheet.dart';
import '../features/sleep/data/sleep_detection_channel.dart';
import '../features/sleep/domain/sleep_detection.dart';
import 'home_widget_sync.dart';
import 'knightly_app.dart';

/// Builds the app's provider container. For the real app ([demo] null) it
/// adds the device services; for the demo it must use [demoOverrides] for
/// [demo] instead of them. [extra] always goes on top.
typedef ContainerBuilder = ProviderContainer Function({AppDatabase? demo, required List<Override> extra});

/// Owns the provider container and swaps it for Demo mode: the demo runs on
/// a brand-new container over a temporary in-memory database, with every
/// outside effect (sync, reminders, widgets, places, sleep detection) cut
/// off, so it can never touch or upload real data. Leaving throws the demo
/// container and its database away and opens a fresh one on the real data.
class KnightlyRoot extends StatefulWidget {
  /// [initial] is a container [build] already made (main warms the theme in
  /// it); it must carry `demoSwitchProvider` set to [relay].
  const KnightlyRoot({super.key, required this.build, required this.relay, this.initial});

  final ContainerBuilder build;
  final DemoRelay relay;
  final ProviderContainer? initial;

  @override
  State<KnightlyRoot> createState() => _KnightlyRootState();
}

/// Hands Demo mode calls to the root, so a container can be built before the
/// root exists.
class DemoRelay implements DemoSwitch {
  DemoSwitch? _target;

  @override
  Future<void> enter() async => _target?.enter();

  @override
  Future<void> leave() async => _target?.leave();
}

class _KnightlyRootState extends State<KnightlyRoot> implements DemoSwitch {
  late ProviderContainer _container =
      widget.initial ?? widget.build(extra: [demoSwitchProvider.overrideWithValue(widget.relay)]);
  AppDatabase? _demoDb;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.relay._target = this;
  }

  @override
  Future<void> enter() async {
    if (_busy || _demoDb != null) return;
    _busy = true;
    try {
      final now = _container.read(clockProvider)();
      final theme = _container.read(activeThemeProvider).storageValue;
      final db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
      await seedDemo(db, now: now, themeStorageValue: theme);
      _demoDb = db;
      await _swap(
        widget.build(
          demo: db,
          extra: [
            demoActiveProvider.overrideWithValue(true),
            demoSwitchProvider.overrideWithValue(widget.relay),
            bootSequenceEnabledProvider.overrideWithValue(false),
          ],
        ),
      );
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> leave() async {
    final db = _demoDb;
    if (_busy || db == null) return;
    _busy = true;
    try {
      _demoDb = null;
      await _swap(
        widget.build(
          extra: [
            demoSwitchProvider.overrideWithValue(widget.relay),
            bootSequenceEnabledProvider.overrideWithValue(false),
            welcomeEnabledProvider.overrideWithValue(false),
          ],
        ),
      );
      await db.close();
    } finally {
      _busy = false;
    }
  }

  Future<void> _swap(ProviderContainer next) async {
    try {
      await next.read(themeControllerProvider.future);
    } catch (_) {
      // Falls back like a normal start.
    }
    final old = _container;
    if (!mounted) {
      next.dispose();
      return;
    }
    setState(() => _container = next);
    // The old tree goes away in the next frame; dispose after that.
    await WidgetsBinding.instance.endOfFrame;
    old.dispose();
  }

  @override
  void dispose() {
    _container.dispose();
    _demoDb?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    key: ObjectKey(_container),
    container: _container,
    child: const KnightlyApp(),
  );
}

/// Everything the demo container replaces: the temporary database, and
/// stand-ins for every service that reaches outside the app.
List<Override> demoOverrides(AppDatabase db) => [
  appDatabaseProvider.overrideWithValue(db),
  notificationGatewayProvider.overrideWithValue(const NoNotifications()),
  accountServiceProvider.overrideWithValue(const _NoAccount()),
  autoSyncEnabledProvider.overrideWithValue(false),
  homeWidgetEnabledProvider.overrideWithValue(false),
  placeWatcherProvider.overrideWithValue(const _NoPlaces()),
  sleepDetectorProvider.overrideWithValue(const _NoSleepDetection()),
  welcomeEnabledProvider.overrideWithValue(false),
];

const _notInDemo = 'Not in the demo. Leave the demo (top of the screen) to use this.';

class _NoAccount implements AccountService {
  const _NoAccount();

  @override
  Future<bool> get available async => false;
  @override
  Future<AccountUser?> current() async => null;
  @override
  Future<AccountUser> signIn() async => throw const AccountException(_notInDemo);
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteAccount() async {}
}

class _NoPlaces implements PlaceWatcher {
  const _NoPlaces();

  @override
  Future<({double lat, double lon})?> here(void Function(String problem) onProblem) async {
    onProblem(_notInDemo);
    return null;
  }

  @override
  Future<void> watch(Place place) async {}
  @override
  Future<void> forget(int placeId) async {}
  @override
  Future<void> mirror(List<Place> places) async {}
}

class _NoSleepDetection implements SleepDetector {
  const _NoSleepDetection();

  @override
  Future<bool> isEnabled() async => false;
  @override
  Future<String?> start() async => 'demo';
  @override
  Future<void> stop() async {}
  @override
  Future<List<SleepSegment>> take() async => const [];
}
