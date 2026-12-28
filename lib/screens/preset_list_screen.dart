import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import '../consts.dart';
import '../data/photo_storage.dart';
import '../data/preset_repository.dart';
import '../models/preset.dart';
import '../numbers.dart';
import '../widgets/preset_sheet.dart';
import '../widgets/sheets.dart';

/// Saved doughs. Tapping one pops it back to the home page, which applies it.
class PresetListScreen extends StatefulWidget {
  final PresetRepository repository;

  /// The percentages now on the home page, ready to be saved.
  final Preset current;

  const PresetListScreen({
    super.key,
    required this.repository,
    required this.current,
  });

  @override
  State<PresetListScreen> createState() => _PresetListScreenState();
}

class _PresetListScreenState extends State<PresetListScreen> {
  List<Preset>? _presets;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;
  String get _locale => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final presets = await widget.repository.getAll();
    if (mounted) setState(() => _presets = presets);
  }

  void _notify(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _saveCurrent() async {
    final preset = await showPresetSheet(context, widget.current);
    if (preset == null) return;
    await widget.repository.insert(preset);
    await _load();
    if (mounted) _notify(_l10n.presetSaved);
  }

  Future<void> _edit(Preset preset) async {
    final updated = await showPresetSheet(context, preset);
    if (updated == null) return;
    await widget.repository.update(updated);
    await _load();
  }

  Future<void> _delete(Preset preset) async {
    final confirmed = await confirmDestructive(
      context,
      title: _l10n.deletePreset,
      message: _l10n.deletePresetConfirm(preset.name),
      action: _l10n.delete,
    );
    if (!confirmed) return;
    await deletePhotos(preset.mediaPaths);
    await widget.repository.delete(preset.id!);
    await _load();
    if (mounted) _notify(_l10n.presetDeleted(preset.name));
  }

  void _showPhotos(List<String> photos, int index) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: PageController(initialPage: index),
              itemCount: photos.length,
              itemBuilder: (_, i) => InteractiveViewer(
                child: Center(
                  child: Image(
                    image: loadPhotoProvider(photos[i]),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: secondaryTextColor,
                        size: 48),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceColor,
                      foregroundColor: primaryTextColor,
                    ),
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presets = _presets;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: secondaryColor,
        scrolledUnderElevation: 0,
        toolbarHeight: 60,
        centerTitle: false,
        titleSpacing: 4,
        title: Text(
          _l10n.savedPresets,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: primaryTextColor,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveCurrent,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(_l10n.saveCurrentParams),
              ),
            ),
          ),
        ),
      ),
      body: presets == null
          ? const Center(child: CircularProgressIndicator())
          : presets.isEmpty
              ? _buildEmpty()
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: presets.length,
                      separatorBuilder: (_, __) =>
                          const Divider(indent: 20, endIndent: 20),
                      itemBuilder: (_, i) => _buildPreset(presets[i]),
                    ),
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Image(
                image: AssetImage('assets/images/pizza.png'), height: 72),
            const SizedBox(height: 20),
            Text(
              _l10n.noPresets,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _l10n.noPresetsHint,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, color: secondaryTextColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreset(Preset preset) {
    const quiet = TextStyle(fontSize: 15, color: secondaryTextColor);
    String perc(num value) => '${formatNumber(value, _locale)}%';
    final yeast =
        preset.yeastType == 'dry' ? _l10n.yeastFullDry : _l10n.yeastFullFresh;
    final values = [
      (_l10n.water, perc(preset.waterPerc)),
      (yeast, perc(preset.yeastPerc)),
      (_l10n.salt, perc(preset.saltPerc)),
      (_l10n.oil, perc(preset.oilPerc)),
      (_l10n.thickness, formatNumber(preset.impastoRatio, _locale)),
    ];

    return InkWell(
      onTap: () => Navigator.pop(context, preset),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    preset.name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    DateFormat.yMMMd(_locale).add_Hm().format(preset.createdAt),
                    style: quiet,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 2,
                    children: [
                      for (final (name, value) in values)
                        Text.rich(
                          TextSpan(text: '$name ', children: [
                            TextSpan(
                              text: value,
                              style: const TextStyle(
                                color: primaryTextColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ]),
                          style: quiet.copyWith(fontSize: 16),
                        ),
                    ],
                  ),
                  if (preset.notes != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      preset.notes!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                  if (preset.mediaPaths.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        for (final (i, path) in preset.mediaPaths.indexed)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => _showPhotos(preset.mediaPaths, i),
                              child: PresetPhoto(path: path, size: 64),
                            ),
                          ),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: _l10n.more,
              iconColor: secondaryTextColor,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => _edit(preset),
                  child: Text(_l10n.edit, style: const TextStyle(fontSize: 17)),
                ),
                PopupMenuItem(
                  value: () => _delete(preset),
                  child: Text(_l10n.delete,
                      style:
                          const TextStyle(fontSize: 17, color: dangerColor)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
