import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan_ai/nutrition.dart';

void main() {
  test('looks up common foods', () {
    expect(Nutrition.lookup('banana')?.kcal, 89);
    expect(Nutrition.lookup('white rice')?.protein, 2.7);
  });
  test('unknown foods do not invent nutrition', () {
    expect(Nutrition.lookup('unknown_bangladeshi_dish'), isNull);
  });
}
