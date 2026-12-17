class NutritionEntry {
  final String name;
  final double kcal, protein, carbs, fat, fiber, sugar;
  const NutritionEntry(this.name, this.kcal, this.protein, this.carbs, this.fat, this.fiber, this.sugar);
}

class Nutrition {
  // Approximate generic cooked values per 100 g. Verify/edit before clinical or commercial use.
  static const Map<String, NutritionEntry> _db = {
    'white rice': NutritionEntry('Cooked white rice', 130, 2.7, 28.2, 0.3, 0.4, 0.1),
    'rice': NutritionEntry('Cooked white rice', 130, 2.7, 28.2, 0.3, 0.4, 0.1),
    'boiled egg': NutritionEntry('Boiled egg', 155, 12.6, 1.1, 10.6, 0, 1.1),
    'egg': NutritionEntry('Whole egg', 143, 12.6, 0.7, 9.5, 0, 0.4),
    'chicken': NutritionEntry('Cooked chicken breast', 165, 31, 0, 3.6, 0, 0),
    'chicken breast': NutritionEntry('Cooked chicken breast', 165, 31, 0, 3.6, 0, 0),
    'lentil': NutritionEntry('Cooked lentils', 116, 9, 20.1, 0.4, 7.9, 1.8),
    'dal': NutritionEntry('Cooked lentils (approx.)', 116, 9, 20.1, 0.4, 7.9, 1.8),
    'chickpea': NutritionEntry('Cooked chickpeas', 164, 8.9, 27.4, 2.6, 7.6, 4.8),
    'chickpeas': NutritionEntry('Cooked chickpeas', 164, 8.9, 27.4, 2.6, 7.6, 4.8),
    'banana': NutritionEntry('Banana', 89, 1.1, 22.8, 0.3, 2.6, 12.2),
    'potato': NutritionEntry('Boiled potato', 87, 1.9, 20.1, 0.1, 1.8, 0.9),
    'spinach': NutritionEntry('Cooked spinach', 23, 3, 3.8, 0.3, 2.4, 0.4),
    'broccoli': NutritionEntry('Broccoli', 35, 2.4, 7.2, 0.4, 3.3, 1.4),
    'fish': NutritionEntry('Cooked lean fish (generic)', 128, 26, 0, 2.7, 0, 0),
    'salmon': NutritionEntry('Cooked salmon', 206, 22.1, 0, 12.4, 0, 0),
    'apple': NutritionEntry('Apple', 52, 0.3, 13.8, 0.2, 2.4, 10.4),
  };

  static NutritionEntry? lookup(String label) {
    final key = label.toLowerCase().replaceAll('_', ' ').replaceAll('-', ' ').trim();
    if (_db.containsKey(key)) return _db[key];
    for (final entry in _db.entries) {
      if (key.contains(entry.key) || entry.key.contains(key)) return entry.value;
    }
    return null;
  }
}
