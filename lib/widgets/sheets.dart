import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../baking_pan.dart';
import '../consts.dart';
import '../numbers.dart';

Future<T?> showAppSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => child,
  );
}

/// Shared frame of every form sheet: title, fields, one full-width action.
class SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget? secondaryAction;

  const SheetFrame({
    super.key,
    required this.title,
    required this.children,
    required this.actionLabel,
    required this.onAction,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ...children,
          const SizedBox(height: 20),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
          if (secondaryAction != null) ...[
            const SizedBox(height: 4),
            secondaryAction!,
          ],
        ],
      ),
    );
  }
}

class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final String? error;
  final bool autofocus;
  final VoidCallback onSubmitted;

  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    required this.onSubmitted,
    this.suffix,
    this.error,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        errorText: error,
        errorMaxLines: 2,
      ),
      onSubmitted: (_) => onSubmitted(),
    );
  }
}

/// Type an exact value. Returns null when dismissed.
class NumberSheet extends StatefulWidget {
  final String title;
  final num value;
  final num defaultValue;
  final String unit;
  final bool allowZero;

  const NumberSheet({
    super.key,
    required this.title,
    required this.value,
    required this.defaultValue,
    required this.unit,
    required this.allowZero,
  });

  @override
  State<NumberSheet> createState() => _NumberSheetState();
}

class _NumberSheetState extends State<NumberSheet> {
  TextEditingController? _controller;
  String? _error;

  String get _locale => Localizations.localeOf(context).languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final text = formatNumber(widget.value, _locale);
    _controller = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _submit() {
    final value = parseNumber(_controller!.text, allowZero: widget.allowZero);
    // Percentages and thickness beyond this are typos, not recipes.
    if (value == null || value > 200) {
      setState(() => _error = AppLocalizations.of(context)!.invalidNumber);
      return;
    }
    Navigator.pop<num>(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SheetFrame(
      title: widget.title,
      actionLabel: l10n.save,
      onAction: _submit,
      secondaryAction: widget.value == widget.defaultValue
          ? null
          : TextButton(
              onPressed: () => Navigator.pop<num>(context, widget.defaultValue),
              child: Text(l10n.restoreValue(
                  '${formatNumber(widget.defaultValue, _locale)} ${widget.unit}')),
            ),
      children: [
        NumberField(
          controller: _controller!,
          label: widget.title,
          suffix: widget.unit,
          error: _error,
          autofocus: true,
          onSubmitted: _submit,
        ),
      ],
    );
  }
}

/// What the pan sheet asks its caller to do.
typedef PanSheetResult = ({BakingPan? pan, bool remove});

class PanSheet extends StatefulWidget {
  final BakingPan? pan;

  const PanSheet({super.key, this.pan});

  @override
  State<PanSheet> createState() => _PanSheetState();
}

class _PanSheetState extends State<PanSheet> {
  late PanShape _shape = widget.pan?.shape ?? PanShape.rectangular;
  final _dim1 = TextEditingController();
  final _dim2 = TextEditingController();
  bool _submitted = false;
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pan = widget.pan;
    if (_filled || pan == null) return;
    _filled = true;
    final locale = Localizations.localeOf(context).languageCode;
    _dim1.text = formatNumber(pan.dim1, locale);
    if (pan.shape == PanShape.rectangular) {
      _dim2.text = formatNumber(pan.dim2, locale);
    }
  }

  @override
  void dispose() {
    _dim1.dispose();
    _dim2.dispose();
    super.dispose();
  }

  void _submit() {
    final rect = _shape == PanShape.rectangular;
    final dim1 = parseNumber(_dim1.text);
    final dim2 = rect ? parseNumber(_dim2.text) : 0.0;
    if (dim1 == null || dim2 == null) {
      setState(() => _submitted = true);
      return;
    }
    Navigator.pop<PanSheetResult>(context, (
      pan: BakingPan(shape: _shape, dim1: dim1, dim2: dim2),
      remove: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rect = _shape == PanShape.rectangular;
    String? error(TextEditingController c) =>
        _submitted && parseNumber(c.text) == null ? l10n.invalidNumber : null;

    return SheetFrame(
      title: widget.pan == null ? l10n.newPan : l10n.editPan,
      actionLabel: widget.pan == null ? l10n.addPan : l10n.save,
      onAction: _submit,
      secondaryAction: widget.pan == null
          ? null
          : TextButton(
              style: TextButton.styleFrom(foregroundColor: dangerColor),
              onPressed: () => Navigator.pop<PanSheetResult>(
                  context, (pan: null, remove: true)),
              child: Text(l10n.removePan),
            ),
      children: [
        SegmentedButton<PanShape>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: PanShape.rectangular,
              icon: const Icon(Icons.rectangle_outlined),
              label: Text(l10n.rectangular),
            ),
            ButtonSegment(
              value: PanShape.circular,
              icon: const Icon(Icons.circle_outlined),
              label: Text(l10n.circular),
            ),
          ],
          selected: {_shape},
          onSelectionChanged: (s) => setState(() => _shape = s.first),
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(0, 48),
            foregroundColor: primaryTextColor,
            selectedForegroundColor: secondaryColor,
            selectedBackgroundColor: primaryColor,
            side: const BorderSide(color: lineColor),
            textStyle: const TextStyle(
              fontFamily: textFontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: NumberField(
                controller: _dim1,
                label: rect ? l10n.widthCm : l10n.diameterCm,
                error: error(_dim1),
                onSubmitted: _submit,
              ),
            ),
            if (rect) ...[
              const SizedBox(width: 12),
              Expanded(
                child: NumberField(
                  controller: _dim2,
                  label: l10n.heightCm,
                  error: error(_dim2),
                  onSubmitted: _submit,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Asks before something is deleted. True only when confirmed.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message,
          style: const TextStyle(fontSize: 17, color: primaryTextColor)),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: primaryTextColor),
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: dangerColor),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
