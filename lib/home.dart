import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'baking_pan.dart';
import 'consts.dart';
import 'data/baking_pan_repository.dart';
import 'data/preferences_repository.dart';
import 'data/preset_repository.dart';
import 'ingredients.dart';
import 'models/preset.dart';
import 'numbers.dart';
import 'screens/preset_list_screen.dart';
import 'widgets/pan_icon.dart';
import 'widgets/preset_sheet.dart';
import 'widgets/recipe_panel.dart';
import 'widgets/sheets.dart';
import 'widgets/stepper_control.dart';

const _languages = {
  'it': 'Italiano',
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'de': 'Deutsch',
  'pt': 'Português',
  'ja': '日本語',
  'tr': 'Türkçe',
};

class Home extends StatefulWidget {
  final PresetRepository presetRepository;
  final BakingPanRepository bakingPanRepository;
  final PreferencesRepository preferencesRepository;
  final ValueChanged<Locale> onLocaleChanged;

  const Home({
    super.key,
    required this.presetRepository,
    required this.bakingPanRepository,
    required this.preferencesRepository,
    required this.onLocaleChanged,
  });

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<BakingPan> _pans = [];
  final _perc = PercIngredients();
  final _thickness = DoublePercIngredient(0.46, 0.01);
  YeastType _yeastType = YeastType.fresh;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;
  String get _locale => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    _loadPans();
  }

  Future<void> _loadPans() async {
    final saved = await widget.bakingPanRepository.getAll();
    if (!mounted) return;
    setState(() {
      _pans = saved.isEmpty ? defaultBakingPans() : saved;
      // Open on a real recipe rather than on a page of zeros.
      _pans.first.counter.setNumber(1);
    });
  }

  void _savePans() => widget.bakingPanRepository.saveAll(_pans);

  Ingredients get _ingredients => _pans.fold(
        Ingredients.zero(),
        (sum, pan) =>
            sum +
            pan.calculateIngredients(_perc, _thickness.value(),
                yeastType: _yeastType),
      );

  bool get _pansAreDefault {
    final defaults = defaultBakingPans();
    return _pans.length == defaults.length &&
        [for (var i = 0; i < _pans.length; i++) _pans[i].sameSizeAs(defaults[i])]
            .every((same) => same);
  }

  // --- Actions ---------------------------------------------------------------

  Future<void> _editPan(BakingPan? pan) async {
    final result =
        await showAppSheet<PanSheetResult>(context, PanSheet(pan: pan));
    if (result == null || !mounted) return;
    if (result.remove) {
      final confirmed = await confirmDestructive(
        context,
        title: _l10n.removePan,
        message: _l10n.removePanConfirm(pan!.getDescription()),
        action: _l10n.remove,
      );
      if (!confirmed || !mounted) return;
      setState(() => _pans.remove(pan));
    } else {
      final edited = result.pan!;
      setState(() {
        if (pan == null) {
          // A pan you just added is one you want to use.
          edited.counter.setNumber(1);
          _pans.add(edited);
        } else {
          edited.counter.setNumber(pan.counter.number);
          _pans[_pans.indexOf(pan)] = edited;
        }
      });
    }
    _savePans();
  }

  Future<void> _resetPans() async {
    final confirmed = await confirmDestructive(
      context,
      title: _l10n.resetPans,
      message: _l10n.resetPansConfirm,
      action: _l10n.restore,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _pans = defaultBakingPans();
      _pans.first.counter.setNumber(1);
    });
    _savePans();
  }

  Future<void> _typeValue(CounterValue counter, String title, String unit,
      {bool allowZero = true}) async {
    final value = await showAppSheet<num>(
      context,
      NumberSheet(
        title: title,
        value: counter.number,
        defaultValue: counter.defaultValue,
        unit: unit,
        allowZero: allowZero,
      ),
    );
    if (value != null && mounted) setState(() => counter.setNumber(value));
  }

  Preset _currentPreset() => Preset(
        name: '',
        createdAt: DateTime.now(),
        waterPerc: _perc.water.value(),
        oilPerc: _perc.oil.value(),
        saltPerc: _perc.salt.value(),
        yeastPerc: _perc.yeast.value(),
        yeastType: _yeastType.name,
        impastoRatio: _thickness.value(),
        mediaPaths: const [],
      );

  Future<void> _savePreset() async {
    final preset = await showPresetSheet(context, _currentPreset());
    if (preset == null) return;
    await widget.presetRepository.insert(preset);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_l10n.presetSaved)));
  }

  Future<void> _openPresets() async {
    final preset = await Navigator.push<Preset>(
      context,
      MaterialPageRoute(
        builder: (_) => PresetListScreen(
          repository: widget.presetRepository,
          current: _currentPreset(),
        ),
      ),
    );
    if (preset == null || !mounted) return;
    setState(() {
      _perc.water.setNumber(preset.waterPerc);
      _perc.oil.setNumber(preset.oilPerc);
      _perc.salt.setNumber(preset.saltPerc);
      _perc.yeast.setNumber(preset.yeastPerc);
      _yeastType = preset.yeastType == 'dry' ? YeastType.dry : YeastType.fresh;
      _thickness.setNumber(preset.impastoRatio);
    });
  }

  void _setLanguage(String code) {
    widget.onLocaleChanged(Locale(code));
    widget.preferencesRepository.setLocale(code);
  }

  // --- Layout ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final panel = RecipePanel(
      ingredients: _ingredients,
      yeastType: _yeastType,
      hasPans: _pans.any((pan) => pan.counter.value() > 0),
      docked: !wide,
    );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._buildPans(),
        const SizedBox(height: 28),
        ..._buildDough(),
      ],
    );

    return Scaffold(
      // The page scrolls behind the panel's curved edge.
      extendBody: true,
      bottomNavigationBar: wide ? null : panel,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 32),
                                child: controls,
                              ),
                            ),
                            SizedBox(
                              width: math.min(360,
                                  MediaQuery.sizeOf(context).width * 0.42),
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 8, 20, 20),
                                child: panel,
                              ),
                            ),
                          ],
                        )
                      : Builder(
                          builder: (context) => SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(20, 8, 14,
                                16 + MediaQuery.paddingOf(context).bottom),
                            child: controls,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Image(
              image: AssetImage('assets/images/pizza.png'),
              height: 34,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                appName,
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 42,
                  height: 1.2,
                  fontFamily: brandFontFamily,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: _l10n.language,
            initialValue: _locale,
            onSelected: _setLanguage,
            itemBuilder: (_) => [
              for (final MapEntry(:key, :value) in _languages.entries)
                PopupMenuItem(
                  value: key,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 17,
                      color: key == _locale ? primaryColor : primaryTextColor,
                    ),
                  ),
                ),
            ],
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Text(
                  _locale.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined, size: 25),
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            tooltip: _l10n.savedPresets,
            onPressed: _openPresets,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, {Widget? action}) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: brandFontFamily,
                  fontSize: 30,
                  height: 1.2,
                  color: primaryTextColor,
                ),
              ),
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  List<Widget> _buildPans() {
    final largest = _pans.fold<double>(
        1, (side, pan) => math.max(side, math.max(pan.dim1, pan.dim2)));
    return [
      _buildSectionTitle(
        _l10n.pans,
        action: _pansAreDefault
            ? null
            : IconButton(
                tooltip: _l10n.resetPans,
                onPressed: _resetPans,
                icon: const Icon(Icons.restart_alt, color: secondaryTextColor),
              ),
      ),
      for (final pan in _pans) ...[
        _buildPanRow(pan, largest),
        const Divider(),
      ],
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          style: TextButton.styleFrom(
              padding: const EdgeInsets.fromLTRB(12, 0, 16, 0)),
          onPressed: () => _editPan(null),
          icon: const Icon(Icons.add, size: 22),
          label: Text(_l10n.addPan),
        ),
      ),
    ];
  }

  Widget _buildPanRow(BakingPan pan, double largest) {
    final count = pan.counter.value();
    final grams = formatNumber(pan.getDough(_thickness.value()), _locale);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            hint: _l10n.editPan,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _editPan(pan),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    PanIcon(pan: pan, largestSide: largest),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _RowLabel(
                        title: pan.getDescription(),
                        subtitle: Text.rich(TextSpan(children: [
                          TextSpan(text: '$grams g  '),
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(Icons.edit_outlined,
                                size: 15, color: secondaryTextColor),
                          ),
                        ])),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        StepperControl(
          label: pan.getDescription(),
          value: '$count',
          valueWidth: 30,
          onDecrement:
              count == 0 ? null : () => setState(pan.counter.decrement),
          onIncrement: () => setState(pan.counter.increment),
        ),
      ],
    );
  }

  List<Widget> _buildDough() {
    final ratio = _thickness.value();
    final thicknessName = ratio < 0.4
        ? _l10n.thin
        : ratio <= 0.55
            ? _l10n.medium
            : _l10n.thick;
    return [
      _buildSectionTitle(
        _l10n.dough,
        action: TextButton.icon(
          onPressed: _savePreset,
          icon: const Icon(Icons.bookmark_add_outlined, size: 22),
          label: Text(_l10n.save),
        ),
      ),
      _buildValueRow(
        label: _l10n.thickness,
        subtitle: Text('$thicknessName, g/cm²'),
        counter: _thickness,
        unit: 'g/cm²',
        display: formatNumber(ratio, _locale),
        min: 0.01,
      ),
      const Divider(),
      _buildPercRow(_l10n.water, _perc.water),
      const Divider(),
      _buildPercRow(_l10n.yeast, _perc.yeast, subtitle: _buildYeastToggle()),
      const Divider(),
      _buildPercRow(_l10n.salt, _perc.salt),
      const Divider(),
      _buildPercRow(_l10n.oil, _perc.oil),
    ];
  }

  Widget _buildPercRow(String label, CounterValue counter,
          {Widget? subtitle}) =>
      _buildValueRow(
        label: label,
        subtitle: subtitle,
        counter: counter,
        unit: '%',
        display: '${formatNumber(counter.number, _locale)}%',
      );

  Widget _buildValueRow({
    required String label,
    required CounterValue counter,
    required String unit,
    required String display,
    Widget? subtitle,
    num min = 0,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      constraints: const BoxConstraints(minHeight: 66),
      child: Row(
        children: [
          Expanded(child: _RowLabel(title: label, subtitle: subtitle)),
          StepperControl(
            label: label,
            value: display,
            onDecrement: counter.number <= min
                ? null
                : () => setState(counter.decrement),
            onIncrement: () => setState(counter.increment),
            onValueTap: () =>
                _typeValue(counter, label, unit, allowZero: min == 0),
          ),
        ],
      ),
    );
  }

  Widget _buildYeastToggle() {
    Widget option(YeastType type, String name) {
      final selected = _yeastType == type;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? primaryTextColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: selected ? secondaryColor : secondaryTextColor,
          ),
        ),
      );
    }

    final fresh = _yeastType == YeastType.fresh;
    return Semantics(
      button: true,
      label: fresh ? _l10n.yeastFullFresh : _l10n.yeastFullDry,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _yeastType = fresh ? YeastType.dry : YeastType.fresh);
        },
        child: Padding(
          padding: const EdgeInsets.only(top: 3, bottom: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                option(YeastType.fresh, _l10n.yeastFresh),
                option(YeastType.dry, _l10n.yeastDry),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowLabel extends StatelessWidget {
  final String title;
  final Widget? subtitle;

  const _RowLabel({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: primaryTextColor,
            ),
          ),
        ),
        if (subtitle != null)
          DefaultTextStyle.merge(
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: secondaryTextColor,
            ),
            child: subtitle!,
          ),
      ],
    );
  }
}
