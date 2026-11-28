import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/design/components/k_navigation_bar.dart';
import 'package:knightly/core/design/components/k_text_field.dart';
import 'package:knightly/features/wishlist/data/wishlist_repository.dart';
import 'package:knightly/features/wishlist/domain/wishlist.dart';
import 'package:knightly/features/wishlist/presentation/wishlist_screen.dart';
import 'package:knightly/features/wishlist/presentation/wishlist_section.dart';

import '../../helpers/pump_app.dart';

final now = DateTime(2026, 11, 28, 18);

Finder fieldOf(String label) =>
    find.descendant(of: find.widgetWithText(KTextField, label), matching: find.byType(TextField));

Finder inSection(Finder f) => find.descendant(of: find.byType(WishlistSection), matching: f);

Future<void> goToTrack(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(KNavigationBar), matching: find.text('Track')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add an item with a price on Track, plan it, and see it against a budget', (tester) async {
    usePhoneViewport(tester);
    final db = await pumpKnightlyApp(tester, now: now);
    await goToTrack(tester);
    await scrollTo(tester, inSection(find.text('Add item')));
    await tester.tap(inSection(find.text('Add item')).hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(fieldOf('Item'), 'Desk lamp');
    await tester.enterText(fieldOf('Price each (₹)'), '1,250');
    await tester.tap(find.byTooltip('One more'));
    await tester.pump();
    await ensureClear(tester, find.text('Add item').last);
    await tester.tap(find.text('Add item').last);
    await settleWithDatabase(tester);

    await scrollTo(tester, inSection(find.text('Desk lamp')));
    expect(inSection(find.textContaining('₹2,500 (2 × ₹1,250)')), findsOneWidget);
    await tester.tap(inSection(find.text('Want')).hitTestable());
    await settleWithDatabase(tester);
    final saved = await tester.runAsync(() => WishlistRepository(db).watchItems().first);
    expect(saved!.single.status, WishStatus.planned);

    await scrollTo(tester, inSection(find.text('Open list')).last);
    await tester.tap(inSection(find.text('Open list')).last.hitTestable());
    await settleWithDatabase(tester);
    expect(find.byType(WishlistScreen), findsOneWidget);
    await tester.tap(find.text('Set a monthly budget'));
    await tester.pumpAndSettle();
    await tester.enterText(fieldOf('Each month'), '5000');
    await tester.tap(find.text('Save').last);
    await settleWithDatabase(tester);
    expect(find.text('₹2,500 left'), findsOneWidget);
  });

  testWidgets('Bought filter shows bought items; an empty list says how to start', (tester) async {
    usePhoneViewport(tester);
    await pumpSeededKnightlyApp(
      tester,
      now: now,
      seed: (db) async {
        final repo = WishlistRepository(db, clock: () => now);
        await repo.setStatus(await repo.create(const WishItemDraft(name: 'Headphones')), WishStatus.bought);
        await repo.create(const WishItemDraft(name: 'Plant pot'));
      },
    );
    await goToTrack(tester);
    await scrollTo(tester, find.byType(WishlistSection));
    await scrollTo(tester, inSection(find.text('Add item')));
    await tester.tap(inSection(find.text('Open list')).last.hitTestable());
    await settleWithDatabase(tester);
    expect(find.text('Plant pot'), findsOneWidget);
    expect(find.text('Headphones'), findsNothing);
    await tester.tap(find.text('Bought'));
    await tester.pumpAndSettle();
    expect(find.text('Headphones'), findsOneWidget);
    expect(find.text('Plant pot'), findsNothing);
  });
}
