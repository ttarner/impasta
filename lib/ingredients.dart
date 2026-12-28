enum YeastType { fresh, dry }

/// Grams, unrounded: rounding happens only when they are shown.
class Ingredients {
  double farina = 0;
  double acqua = 0;
  double lievito = 0;
  double sale = 0;
  double olio = 0;

  Ingredients.zero();
  Ingredients(this.farina, this.acqua, this.lievito, this.sale, this.olio);

  double get total => farina + acqua + lievito + sale + olio;

  Ingredients operator +(Ingredients other) {
    return Ingredients(
      farina + other.farina,
      acqua + other.acqua,
      lievito + other.lievito,
      sale + other.sale,
      olio + other.olio,
    );
  }
}

/// A number the user can step up and down, type in, or restore.
class CounterValue {
  CounterValue(this._value, this.step, {this.decimals = 0})
      : defaultValue = _value;

  num _value;
  final num defaultValue;
  final num step;
  final int decimals;

  num get number => _value;

  bool get isDefault => _value == defaultValue;

  /// Rounds to [decimals] so repeated steps never drift (2.4000000000000004).
  void setNumber(num value) {
    final rounded = num.parse(value.toStringAsFixed(decimals));
    _value = rounded < 0 ? 0 : rounded;
  }

  void increment() => setNumber(_value + step);
  void decrement() => setNumber(_value - step);
  void restore() => _value = defaultValue;
}

class IntPercIngredient extends CounterValue {
  IntPercIngredient(int super.value, int super.step);

  int value() => number.round();
}

class DoublePercIngredient extends CounterValue {
  DoublePercIngredient(double super.value, double super.step)
      : super(decimals: 2);

  double value() => number.toDouble();
}

class PercIngredients {
  IntPercIngredient water = IntPercIngredient(75, 1);
  DoublePercIngredient oil = DoublePercIngredient(6.00, 0.5);
  DoublePercIngredient salt = DoublePercIngredient(2.40, 0.1);
  DoublePercIngredient yeast = DoublePercIngredient(1.10, 0.1);
}
