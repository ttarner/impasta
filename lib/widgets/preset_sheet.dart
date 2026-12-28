import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../consts.dart';
import '../data/photo_storage.dart';
import '../models/preset.dart';
import 'sheets.dart';

/// Name, notes and photos of a preset. Returns the preset to store, or null
/// when dismissed. Photo files that end up unused are deleted here.
Future<Preset?> showPresetSheet(BuildContext context, Preset preset) async {
  final photos = List<String>.from(preset.mediaPaths);
  final everSeen = {...photos};
  final result = await showAppSheet<Preset>(
    context,
    _PresetSheet(preset: preset, photos: photos, onPhotoSaved: everSeen.add),
  );
  final kept = result?.mediaPaths ?? preset.mediaPaths;
  await deletePhotos(everSeen.where((p) => !kept.contains(p)).toList());
  return result;
}

class _PresetSheet extends StatefulWidget {
  final Preset preset;
  final List<String> photos;
  final ValueChanged<String> onPhotoSaved;

  const _PresetSheet({
    required this.preset,
    required this.photos,
    required this.onPhotoSaved,
  });

  @override
  State<_PresetSheet> createState() => _PresetSheetState();
}

class _PresetSheetState extends State<_PresetSheet> {
  late final _name = TextEditingController(text: widget.preset.name);
  late final _notes = TextEditingController(text: widget.preset.notes ?? '');

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _defaultName(AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).languageCode;
    return l10n.defaultPresetName(
        DateFormat.MMMd(locale).format(widget.preset.createdAt));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.preset.id == null && _name.text.isEmpty) {
      _name.text = _defaultName(AppLocalizations.of(context)!);
    }
  }

  void _submit() {
    final name = _name.text.trim();
    final notes = _notes.text.trim();
    final fallback = widget.preset.name.isEmpty
        ? _defaultName(AppLocalizations.of(context)!)
        : widget.preset.name;
    Navigator.pop(
      context,
      widget.preset.copyWith(
        name: name.isEmpty ? fallback : name,
        notes: notes,
        clearNotes: notes.isEmpty,
        mediaPaths: widget.photos,
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showAppSheet<ImageSource>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(l10n.takePhoto, style: const TextStyle(fontSize: 18)),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.pickFromGallery,
                style: const TextStyle(fontSize: 18)),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
    if (source == null) return;
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null) return;
    final saved = await savePhoto(picked);
    if (!mounted) {
      await deletePhotos([saved]);
      return;
    }
    widget.onPhotoSaved(saved);
    setState(() => widget.photos.add(saved));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SheetFrame(
      title:
          widget.preset.id == null ? l10n.saveCurrentParams : l10n.editPreset,
      actionLabel: l10n.save,
      onAction: _submit,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(labelText: l10n.presetName),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          textCapitalization: TextCapitalization.sentences,
          minLines: 2,
          maxLines: 5,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            labelText: l10n.presetNotes,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final path in widget.photos)
              Stack(
                children: [
                  PresetPhoto(path: path, size: 72),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      tooltip: l10n.remove,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                          width: 40, height: 40),
                      onPressed: () =>
                          setState(() => widget.photos.remove(path)),
                      icon: const DecoratedBox(
                        decoration: BoxDecoration(
                            color: secondaryColor, shape: BoxShape.circle),
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.close, size: 16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            Tooltip(
              message: l10n.takePhoto,
              child: Material(
                color: secondaryColor,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickPhoto,
                  child: const SizedBox.square(
                    dimension: 72,
                    child: Icon(Icons.add_a_photo_outlined,
                        color: primaryColor),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class PresetPhoto extends StatelessWidget {
  final String path;
  final double size;

  const PresetPhoto({super.key, required this.path, required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image(
        image: loadPhotoProvider(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          color: lineColor,
          child: const Icon(Icons.broken_image_outlined,
              color: secondaryTextColor),
        ),
      ),
    );
  }
}
