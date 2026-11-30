// ignore_for_file: deprecated_member_use
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum TemplateKind { business, festival }

class _TemplatePreset {
  const _TemplatePreset(this.name, this.title, this.subtitle, this.action, this.colors);
  final String name;
  final String title;
  final String subtitle;
  final String action;
  final List<Color> colors;
}

const _businessPresets = [
  _TemplatePreset('Grand Opening', 'WE ARE OPEN', 'A new experience is waiting for you', 'VISIT US TODAY', [Color(0xFF102A43), Color(0xFF28666E)]),
  _TemplatePreset('Special Offer', 'SPECIAL OFFER', 'Great deals. Limited time.', 'SHOP NOW', [Color(0xFF7F1D1D), Color(0xFFEA580C)]),
  _TemplatePreset('New Product', 'JUST LAUNCHED', 'Meet your new favourite', 'DISCOVER MORE', [Color(0xFF312E81), Color(0xFF7C3AED)]),
  _TemplatePreset('Service Promo', 'MADE FOR YOU', 'Quality service you can trust', 'BOOK NOW', [Color(0xFF134E4A), Color(0xFF0F766E)]),
];
const _festivalPresets = [
  _TemplatePreset('Diwali', 'HAPPY DIWALI', 'May your home shine with joy and prosperity', 'SHUBH DEEPAVALI', [Color(0xFF7C2D12), Color(0xFFF59E0B)]),
  _TemplatePreset('Navratri', 'HAPPY NAVRATRI', 'Celebrate devotion, dance and togetherness', 'JAI MATA DI', [Color(0xFF581C87), Color(0xFFDB2777)]),
  _TemplatePreset('Holi', 'HAPPY HOLI', 'Let colours bring happiness to your life', 'PLAY SAFE • STAY HAPPY', [Color(0xFF9D174D), Color(0xFF7C3AED)]),
  _TemplatePreset('New Year', 'HAPPY NEW YEAR', 'New hopes. New beginnings. New memories.', 'WELCOME THE NEW YEAR', [Color(0xFF0F172A), Color(0xFF1D4ED8)]),
];

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});
  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  final _previewKey = GlobalKey();
  final _picker = ImagePicker();
  final _brand = TextEditingController(text: 'YOUR BRAND');
  final _headline = TextEditingController();
  final _subtitle = TextEditingController();
  final _action = TextEditingController();
  TemplateKind _kind = TemplateKind.business;
  int _selected = 0;
  File? _photo;
  bool _busy = false;
  String? _status;

  List<_TemplatePreset> get _presets =>
      _kind == TemplateKind.business ? _businessPresets : _festivalPresets;
  _TemplatePreset get _preset => _presets[_selected];

  @override
  void initState() {
    super.initState();
    _applyPreset();
  }

  void _applyPreset() {
    final p = _preset;
    _headline.text = p.title;
    _subtitle.text = p.subtitle;
    _action.text = p.action;
  }

  void _changeKind(TemplateKind kind) {
    setState(() {
      _kind = kind;
      _selected = 0;
      _photo = null;
      _applyPreset();
      _status = null;
    });
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (picked != null && mounted) setState(() => _photo = File(picked.path));
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() { _busy = true; _status = 'Preparing your design…'; });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final render = _previewKey.currentContext?.findRenderObject();
      if (render is! RenderRepaintBoundary) throw StateError('Preview is not ready');
      final image = await render.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw StateError('Could not encode design');
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/pixelmitra-template-${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'Designed with PixelMitra');
      if (mounted) setState(() => _status = 'PNG exported. Your design is saved on this device.');
    } catch (_) {
      if (mounted) setState(() => _status = 'Could not export this design. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _brand.dispose();
    _headline.dispose();
    _subtitle.dispose();
    _action.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Business & Festival Templates')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<TemplateKind>(
          segments: const [
            ButtonSegment(value: TemplateKind.business, label: Text('Business'), icon: Icon(Icons.storefront)),
            ButtonSegment(value: TemplateKind.festival, label: Text('Festival'), icon: Icon(Icons.celebration)),
          ],
          selected: {_kind},
          onSelectionChanged: (values) => _changeKind(values.first),
        ),
        const SizedBox(height: 16),
        Text('Choose a ${_kind == TemplateKind.business ? "business" : "festival"} design',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          height: 94,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _presets.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final preset = _presets[index];
              return InkWell(
                onTap: () => setState(() { _selected = index; _applyPreset(); }),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 118,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: preset.colors),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _selected == index ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 3),
                  ),
                  alignment: Alignment.bottomLeft,
                  child: Text(preset.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        RepaintBoundary(
          key: _previewKey,
          child: AspectRatio(
            aspectRatio: 1,
            child: _DesignPreview(
              preset: _preset,
              brand: _brand.text,
              headline: _headline.text,
              subtitle: _subtitle.text,
              action: _action.text,
              photo: _photo,
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickPhoto,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(_photo == null ? 'Add your photo (optional)' : 'Change photo'),
        ),
        if (_photo != null)
          TextButton.icon(
            onPressed: _busy ? null : () => setState(() => _photo = null),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remove photo'),
          ),
        const SizedBox(height: 8),
        TextField(controller: _brand, decoration: const InputDecoration(labelText: 'Brand / business name', border: OutlineInputBorder()), onChanged: (_) => setState(() {})),
        const SizedBox(height: 10),
        TextField(controller: _headline, decoration: const InputDecoration(labelText: 'Main heading', border: OutlineInputBorder()), onChanged: (_) => setState(() {})),
        const SizedBox(height: 10),
        TextField(controller: _subtitle, maxLines: 2, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()), onChanged: (_) => setState(() {})),
        const SizedBox(height: 10),
        TextField(controller: _action, decoration: const InputDecoration(labelText: 'Call to action / greeting', border: OutlineInputBorder()), onChanged: (_) => setState(() {})),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _export,
          icon: const Icon(Icons.download),
          label: Text(_busy ? 'Exporting…' : 'Export and share PNG'),
        ),
        if (_status != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_status!)),
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('Templates are created and exported locally. Your selected photo is not sent to an AI provider.', style: TextStyle(fontSize: 12)),
        ),
      ],
    ),
  );
}

class _DesignPreview extends StatelessWidget {
  const _DesignPreview({
    required this.preset,
    required this.brand,
    required this.headline,
    required this.subtitle,
    required this.action,
    required this.photo,
  });
  final _TemplatePreset preset;
  final String brand;
  final String headline;
  final String subtitle;
  final String action;
  final File? photo;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: preset.colors,
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (photo != null) Opacity(opacity: 0.28, child: Image.file(photo!, fit: BoxFit.cover)),
        Positioned(
          top: 18,
          left: 18,
          right: 18,
          child: Text(
            brand.trim().isEmpty ? 'YOUR BRAND' : brand,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 2),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome, color: Color(0xFFFFE7A3), size: 34),
                const SizedBox(height: 18),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 31, height: 1.08, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 24,
          left: 24,
          right: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Text(
              action,
              textAlign: TextAlign.center,
              style: TextStyle(color: preset.colors.first, fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
          ),
        ),
        Positioned(
          bottom: 8,
          right: 10,
          child: Text('PIXELMITRA', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 8, letterSpacing: 2)),
        ),
      ],
    ),
  );
}
