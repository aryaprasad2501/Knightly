import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/design/ambient/k_classic_scene.dart';
import 'package:knightly/core/design/components/k_brand_mark.dart';
import 'package:knightly/core/design/components/k_navigation_bar.dart';
import 'package:knightly/core/design/theme/k_hud_colors.dart';
import 'package:knightly/core/design/theme/knightly_style.dart';
import 'package:knightly/core/design/theme/knightly_themes.dart';
import 'package:knightly/features/settings/data/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);

  test('Classic is its own theme and style', () {
    final classic = KnightlyThemeId.fromStorage('classic');
    expect(classic, KnightlyThemeId.classic);
    expect(classic.style.isClassic, isTrue);
    expect(classic.style.isTactical, isFalse);
    expect(classic.palette, isNot(KnightlyThemeId.shadowCat.palette));
    expect(KnightlyStyle.classic.panel(), isA<RoundedRectangleBorder>());
  });

  test('the quiet sky and the engraved header paint', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final time = ValueNotifier<double>(12.5);
    ClassicScenePainter(
      palette: KnightlyThemeId.classic.palette,
      time: time,
    ).paint(canvas, const Size(360, 400));
    ClassicHeaderPainter(KnightlyThemeId.classic.palette).paint(canvas, const Size(360, 130));
    recorder.endRecording().dispose();
    time.dispose();
  });

  Finder themePictures() => find.byWidgetPredicate((w) {
    if (w is! Image) return false;
    final image = w.image;
    return image is AssetImage &&
        (image.assetName.contains('/panels/') || image.assetName.contains('/backdrops/'));
  });

  testWidgets('choosing Classic in Settings changes the whole app, without pictures', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester, now: now);
    await openSettings(tester);
    await scrollTo(tester, find.text('CLASSIC'));
    await tester.tap(find.text('CLASSIC').hitTestable());
    await settleWithDatabase(tester);
    await tester.pump(const Duration(seconds: 1));
    await settleWithDatabase(tester);

    final context = tester.element(find.byType(Scaffold).hitTestable().first);
    expect(Theme.of(context).extension<KnightlyStyle>()!.isClassic, isTrue);
    expect(KHudColors.of(context), KHudColors.classic);
  });

  testWidgets('Classic tabs show no theme pictures and the plain dock', (tester) async {
    usePhoneViewport(tester);
    await pumpSeededKnightlyApp(
      tester,
      now: now,
      seed: (db) => SettingsRepository(db).write('appearance.theme', 'classic'),
    );
    for (final tab in ['Track', 'Insights', 'Calendar', 'Tasks', 'Home']) {
      await tester.tap(find.descendant(of: find.byType(KNavigationBar), matching: find.text(tab)));
      await settleWithDatabase(tester);
      expect(themePictures().hitTestable(), findsNothing, reason: tab);
    }
    await openSettings(tester);
    expect(find.byType(KBrandMark), findsWidgets);
    expect(find.text('K'), findsWidgets, reason: 'the Classic monogram');
  });
}
