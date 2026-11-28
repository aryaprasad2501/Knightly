import 'package:flutter/widgets.dart';

import 'units.dart';

/// Hands the person's display units down the tree. The app root provides it;
/// without one everything shows metric.
class KUnits extends InheritedWidget {
  const KUnits({super.key, required this.units, required super.child});

  final Units units;

  static Units of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KUnits>()?.units ?? Units.metric;

  @override
  bool updateShouldNotify(KUnits oldWidget) => oldWidget.units != units;
}

extension UnitsContext on BuildContext {
  /// The display units (`context.units.water(ml)`, `.weightOf(kg)`, `.height(cm)`).
  Units get units => KUnits.of(this);
}
