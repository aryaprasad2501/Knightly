import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/units/units.dart';

void main() {
  const imperial = Units(volume: VolumeUnit.flOz, weight: WeightUnit.lb, length: LengthUnit.ftIn);

  test('metric matches the old formats', () {
    expect(
      [
        for (final ml in [250, 1000, 1250, 1500, 2000, 1330]) Units.metric.water(ml),
      ],
      ['250 ml', '1 L', '1.25 L', '1.5 L', '2 L', '1.33 L'],
    );
    expect(
      [Units.metric.weightOf(60), Units.metric.weightOf(62.5), Units.metric.weightOf(12000)],
      ['60 kg', '62.5 kg', '12.0 t'],
    );
    expect(Units.metric.height(178), '178 cm');
  });

  test('imperial shows fl oz, lb and feet and inches', () {
    expect(imperial.water(250), '8.5 fl oz');
    expect(imperial.water(2000), '68 fl oz');
    expect(imperial.weightOf(70), '154 lb');
    expect(imperial.weightOf(20), '44.1 lb');
    expect(imperial.height(178), '5′ 10″');
    expect(imperial.height(182.8), '6′ 0″', reason: '71.97 in rounds to 72, which carries to 6 ft');
  });

  test('entry converts back to stored metric', () {
    expect(imperial.fromWeight(100), closeTo(45.359, 0.001));
    expect(imperial.toWeight(imperial.fromWeight(135)), closeTo(135, 1e-9));
    expect(Units.metric.fromWeight(80), 80);
    expect(Units.cmFromFeetInches(5, 10), closeTo(177.8, 1e-9));
    expect(Units.feetInches(Units.cmFromFeetInches(5, 10)), (5, 10));
  });
}
