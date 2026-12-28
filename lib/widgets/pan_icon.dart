import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../baking_pan.dart';
import '../consts.dart';

/// The pan drawn to scale against the largest one in the list.
/// Empty outline when unused, full of (orange) dough when it is in the recipe.
class PanIcon extends StatelessWidget {
  static const double extent = 48;

  final BakingPan pan;
  final double largestSide;

  const PanIcon({super.key, required this.pan, required this.largestSide});

  @override
  Widget build(BuildContext context) {
    final round = pan.shape == PanShape.circular;
    double side(double cm) => math.max(12, cm / largestSide * extent);
    final width = side(pan.dim1);
    final height = round ? width : side(pan.dim2);
    final filled = pan.counter.value() > 0;
    final still = MediaQuery.disableAnimationsOf(context);

    return SizedBox.square(
      dimension: extent,
      child: Center(
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: filled ? primaryColor : primaryColor.withOpacity(0),
            border: Border.all(
              color: filled ? primaryColor : secondaryTextColor,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(round ? width / 2 : 5),
          ),
        ),
      ),
    );
  }
}
