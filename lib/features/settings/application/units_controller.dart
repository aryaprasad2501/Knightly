import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/units/units.dart';
import '../data/settings_repository.dart';

/// Settings › Units: water, weight and height units (`units.volume`,
/// `units.weight`, `units.length`). Metric by default. Display only: data
/// stays metric.
class UnitsController extends AsyncNotifier<Units> {
  static const volumeKey = 'units.volume';
  static const weightKey = 'units.weight';
  static const lengthKey = 'units.length';

  @override
  Future<Units> build() async {
    final repo = ref.watch(settingsRepositoryProvider);
    T pick<T extends Enum>(List<T> values, String? stored, T fallback) =>
        values.where((v) => v.name == stored).firstOrNull ?? fallback;
    return Units(
      volume: pick(VolumeUnit.values, await repo.read(volumeKey), VolumeUnit.ml),
      weight: pick(WeightUnit.values, await repo.read(weightKey), WeightUnit.kg),
      length: pick(LengthUnit.values, await repo.read(lengthKey), LengthUnit.cm),
    );
  }

  Future<void> set(Units units) async {
    state = AsyncData(units);
    final repo = ref.read(settingsRepositoryProvider);
    await repo.write(volumeKey, units.volume.name);
    await repo.write(weightKey, units.weight.name);
    await repo.write(lengthKey, units.length.name);
  }
}

final unitsControllerProvider = AsyncNotifierProvider<UnitsController, Units>(UnitsController.new);

/// The units to show right now (metric while loading).
final unitsProvider = Provider<Units>((ref) => ref.watch(unitsControllerProvider).value ?? Units.metric);
