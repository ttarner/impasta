import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import '../consts.dart';
import '../ingredients.dart';

/// The answer: how many grams of everything. The only solid orange in the app.
class RecipePanel extends StatelessWidget {
  final Ingredients ingredients;
  final YeastType yeastType;
  final bool hasPans;

  /// Docked to the bottom of a phone (true) or standing beside the controls.
  final bool docked;

  const RecipePanel({
    super.key,
    required this.ingredients,
    required this.yeastType,
    required this.hasPans,
    required this.docked,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final yeast = yeastType == YeastType.fresh
        ? l10n.yeastFullFresh
        : l10n.yeastFullDry;
    return docked
        ? _buildDocked(context, l10n, yeast)
        : _buildStanding(context, l10n, yeast);
  }

  Widget _buildDocked(
      BuildContext context, AppLocalizations l10n, String yeast) {
    return ClipPath(
      clipper: const _CrustClipper(),
      child: ColoredBox(
        color: primaryColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Kept in the tree when empty so the panel never changes size.
                Visibility.maintain(
                  visible: hasPans,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [
                        _Amount(l10n.flour, ingredients.farina, size: 40),
                        const SizedBox(width: 16),
                        _Amount(l10n.water, ingredients.acqua, size: 40),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        _Amount(yeast, ingredients.lievito, size: 25),
                        const SizedBox(width: 12),
                        _Amount(l10n.salt, ingredients.sale, size: 25),
                        const SizedBox(width: 12),
                        _Amount(l10n.oil, ingredients.olio, size: 25),
                      ]),
                    ],
                  ),
                ),
                if (!hasPans) _hint(l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStanding(
      BuildContext context, AppLocalizations l10n, String yeast) {
    // A phone on its side has room for five rows only if they are tighter.
    final short = MediaQuery.sizeOf(context).height < 500;
    final large = short ? 32.0 : 40.0;
    final small = short ? 23.0 : 26.0;
    Widget row(String name, int grams, double size) => Padding(
          padding: EdgeInsets.symmetric(vertical: short ? 2 : 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _labelStyle(18),
                ),
              ),
              const SizedBox(width: 12),
              _Grams(grams, size: size),
            ],
          ),
        );
    return Material(
      color: primaryColor,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ingredients,
              style: const TextStyle(
                fontFamily: brandFontFamily,
                fontSize: 32,
                color: secondaryColor,
              ),
            ),
            const SizedBox(height: 4),
            if (hasPans) ...[
              row(l10n.flour, ingredients.farina, large),
              row(l10n.water, ingredients.acqua, large),
              row(yeast, ingredients.lievito, small),
              row(l10n.salt, ingredients.sale, small),
              row(l10n.oil, ingredients.olio, small),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: _hint(l10n),
              ),
          ],
        ),
      ),
    );
  }

  Widget _hint(AppLocalizations l10n) => Text(
        l10n.pickPansHint,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: secondaryColor,
        ),
      );
}

TextStyle _labelStyle(double size) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: secondaryColor,
    );

class _Amount extends StatelessWidget {
  final String name;
  final int grams;
  final double size;

  const _Amount(this.name, this.grams, {required this.size});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _labelStyle(15),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _Grams(grams, size: size),
            ),
          ],
        ),
      ),
    );
  }
}

class _Grams extends StatelessWidget {
  final int grams;
  final double size;

  const _Grams(this.grams, {required this.size});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return Text.rich(
      TextSpan(
        text: NumberFormat.decimalPattern(locale).format(grams),
        children: [
          TextSpan(text: ' g', style: TextStyle(fontSize: size * 0.55)),
        ],
      ),
      style: TextStyle(
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: secondaryColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// A shallow arc, like the edge of a pizza coming up from below.
class _CrustClipper extends CustomClipper<Path> {
  static const double rise = 18;

  const _CrustClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, rise)
    ..quadraticBezierTo(size.width / 2, -rise, size.width, rise)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_CrustClipper oldClipper) => false;
}
