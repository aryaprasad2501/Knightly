import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/features/settings/data/settings_repository.dart';
import 'package:knightly/features/water/presentation/water_section.dart';
import 'package:knightly/features/workouts/presentation/body_stats_card.dart';

import '../../helpers/pump_app.dart';
import '../water/water_flow_test.dart' show goToTab, inWater;

void main() {
  final now = DateTime(2026, 11, 29, 9);

  testWidgets('Settings › Units switches water, weight and height; data stays metric', (tester) async {
    usePhoneViewport(tester);
    final db = await pumpSeededKnightlyApp(
      tester,
      now: now,
      seed: (db) => SettingsRepository(db).write('body.stats', '70,178'),
    );

    await openSettings(tester);
    await scrollTo(tester, find.text('Units'));
    await tester.tap(find.text('Units').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('fl oz (US)'));
    await settleWithDatabase(tester);
    await tester.tap(find.text('lb'));
    await settleWithDatabase(tester);
    await tester.tap(find.text('ft / in'));
    await settleWithDatabase(tester);
    expect(find.textContaining('8.5 fl oz · 154 lb · 5′ 9″'), findsOneWidget);

    final stored = await tester.runAsync(() => SettingsRepository(db).read('units.weight'));
    expect(stored, 'lb');

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await backToTabs(tester);
    await goToTab(tester, 'Track');
    await scrollTo(tester, find.byType(WaterSection));
    expect(inWater(find.text('0 fl oz')), findsOneWidget);
    await scrollTo(tester, find.byType(BodyStatsCard));
    expect(find.text('154 lb'), findsOneWidget);
    expect(find.text('5′ 10″'), findsOneWidget);
  });
}
