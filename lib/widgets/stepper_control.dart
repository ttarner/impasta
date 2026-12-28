import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../consts.dart';

/// "−  value  +". Hold a button to keep stepping; tap the value to type it.
class StepperControl extends StatelessWidget {
  final String label;
  final String value;
  final double valueWidth;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback? onValueTap;

  const StepperControl({
    super.key,
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    this.valueWidth = 56,
    this.onValueTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = SizedBox(
      width: valueWidth,
      height: 48,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: primaryTextColor,
              fontFeatures: const [FontFeature.tabularFigures()],
              decoration: onValueTap == null ? null : TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: secondaryTextColor,
            ),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HoldButton(
          icon: Icons.remove,
          label: l10n.decrease(label),
          onStep: onDecrement,
        ),
        onValueTap == null
            ? text
            : Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onValueTap,
                  child: text,
                ),
              ),
        _HoldButton(
          icon: Icons.add,
          label: l10n.increase(label),
          onStep: onIncrement,
        ),
      ],
    );
  }
}

class _HoldButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onStep;

  const _HoldButton({
    required this.icon,
    required this.label,
    required this.onStep,
  });

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  Timer? _timer;

  void _step() {
    if (widget.onStep == null) return _stop();
    HapticFeedback.lightImpact();
    widget.onStep!();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onStep != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onLongPressStart: enabled
            ? (_) {
                _step();
                _timer = Timer.periodic(
                    const Duration(milliseconds: 110), (_) => _step());
              }
            : null,
        onLongPressEnd: (_) => _stop(),
        onLongPressCancel: _stop,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Material(
              color: enabled ? surfaceColor : Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? _step : null,
                child: SizedBox.square(
                  dimension: 44,
                  child: Icon(
                    widget.icon,
                    size: 22,
                    color: enabled ? primaryColor : const Color(0xFF6B6560),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
