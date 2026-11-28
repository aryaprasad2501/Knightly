/// Display units. Data is always stored metric (ml, kg, cm); only what is
/// shown and typed in converts.
library;

enum VolumeUnit {
  ml('ml / L'),
  flOz('fl oz (US)');

  const VolumeUnit(this.label);
  final String label;
}

enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.label);
  final String label;
}

enum LengthUnit {
  cm('cm'),
  ftIn('ft / in');

  const LengthUnit(this.label);
  final String label;
}

class Units {
  const Units({this.volume = VolumeUnit.ml, this.weight = WeightUnit.kg, this.length = LengthUnit.cm});

  static const metric = Units();

  static const mlPerFlOz = 29.5735;
  static const kgPerLb = 0.45359237;
  static const cmPerInch = 2.54;

  final VolumeUnit volume;
  final WeightUnit weight;
  final LengthUnit length;

  Units copyWith({VolumeUnit? volume, WeightUnit? weight, LengthUnit? length}) =>
      Units(volume: volume ?? this.volume, weight: weight ?? this.weight, length: length ?? this.length);

  /// "250 ml", "1.5 L" or "8 fl oz".
  String water(num ml) {
    if (volume == VolumeUnit.flOz) return '${_trim(ml / mlPerFlOz, ml / mlPerFlOz >= 20 ? 0 : 1)} fl oz';
    if (ml < 1000) return '${ml.round()} ml';
    return '${_trim(ml / 1000, 2)} L';
  }

  /// "62.5 kg", "1.2 t" for big volumes, or "138 lb".
  String weightOf(num kg) {
    if (weight == WeightUnit.kg) {
      if (kg >= 10000) return '${(kg / 1000).toStringAsFixed(1)} t';
      return '${_trim(kg, 1)} kg';
    }
    final v = toWeight(kg);
    return '${_trim(v, v >= 100 ? 0 : 1)} ${weight.label}';
  }

  /// "178 cm" or "5′ 10″".
  String height(num cm) {
    if (length == LengthUnit.cm) return '${cm.round()} cm';
    final (ft, inch) = feetInches(cm);
    return '$ft′ $inch″';
  }

  /// kg → the weight unit, and back (for entry fields).
  double toWeight(num kg) => weight == WeightUnit.kg ? kg.toDouble() : kg / kgPerLb;
  double fromWeight(num value) => weight == WeightUnit.kg ? value.toDouble() : value * kgPerLb;

  /// Whole feet and inches for [cm] (inches rounded; 12″ carries over).
  static (int, int) feetInches(num cm) {
    final total = (cm / cmPerInch).round();
    return (total ~/ 12, total % 12);
  }

  static double cmFromFeetInches(int feet, int inches) => (feet * 12 + inches) * cmPerInch;

  /// [v] with at most [decimals] places and no trailing ".0".
  static String _trim(num v, int decimals) {
    final s = v.toStringAsFixed(decimals);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  @override
  bool operator ==(Object other) =>
      other is Units && other.volume == volume && other.weight == weight && other.length == length;

  @override
  int get hashCode => Object.hash(volume, weight, length);
}
