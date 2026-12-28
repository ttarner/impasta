import 'dart:math' as math;
import 'ingredients.dart';

enum PanShape { rectangular, circular }

class BakingPan {
  final PanShape shape;
  final double dim1; // width (rect) or diameter (circle)
  final double dim2; // height (rect), unused for circle
  IntPercIngredient counter = IntPercIngredient(0, 1);

  BakingPan({
    required this.shape,
    required this.dim1,
    this.dim2 = 0,
  });

  double get area {
    switch (shape) {
      case PanShape.rectangular:
        return dim1 * dim2;
      case PanShape.circular:
        final r = dim1 / 2;
        return math.pi * r * r;
    }
  }

  int getDough(double ratio) {
    return (area * ratio).round();
  }

  String getDescription() {
    switch (shape) {
      case PanShape.rectangular:
        return '${_cm(dim1)} × ${_cm(dim2)} cm';
      case PanShape.circular:
        return 'Ø ${_cm(dim1)} cm';
    }
  }

  static String _cm(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';

  bool sameSizeAs(BakingPan other) =>
      shape == other.shape && dim1 == other.dim1 && dim2 == other.dim2;

  Map<String, dynamic> toMap() => {
        'shape': shape.name,
        'dim1': dim1,
        'dim2': dim2,
      };

  factory BakingPan.fromMap(Map<String, dynamic> map) => BakingPan(
        shape: PanShape.values.byName(map['shape'] as String),
        dim1: (map['dim1'] as num).toDouble(),
        dim2: (map['dim2'] as num?)?.toDouble() ?? 0,
      );

  /// Splits the dough of these pans into ingredients. Percentages are baker's
  /// percentages (of the flour) and the parts add up to the dough weight.
  Ingredients calculateIngredients(
      PercIngredients percIngredients, double impastoRatio,
      {YeastType yeastType = YeastType.fresh}) {
    final dough = area * impastoRatio * counter.value();
    final water = percIngredients.water.value() / 100;
    final salt = percIngredients.salt.value() / 100;
    final oil = percIngredients.oil.value() / 100;
    // The percentage is for fresh yeast; dry yeast takes a third of it.
    final yeast = percIngredients.yeast.value() /
        100 /
        (yeastType == YeastType.dry ? 3 : 1);
    final flour = dough / (1 + water + yeast + salt + oil);
    return Ingredients(
        flour, flour * water, flour * yeast, flour * salt, flour * oil);
  }
}

List<BakingPan> defaultBakingPans() {
  return [
    BakingPan(shape: PanShape.rectangular, dim1: 40, dim2: 30),
    BakingPan(shape: PanShape.circular, dim1: 28),
    BakingPan(shape: PanShape.circular, dim1: 20),
  ];
}
