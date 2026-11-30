// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import 'ai_operation_service.dart';

class BackgroundRemovalScreen extends StatefulWidget {
  const BackgroundRemovalScreen({super.key});

  @override
  State<BackgroundRemovalScreen> createState() => _BackgroundRemovalScreenState();
}

class _BackgroundRemovalScreenState extends State<BackgroundRemovalScreen> {
  final _picker = ImagePicker();
  final _service = AiOperationService();
  File? _source;
  File? _result;
  AiProviderId _provider = AiProviderId.openAi;
  bool _busy = false;
  String? _status;

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _source = File(picked.path);
      _result = null;
      _status = null;
    });
  }

  Future<bool> _confirmUpload() async {
    final provider =
        _provider == AiProviderId.openAi ? 'OpenAI' : 'Google Gemini';
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Send image to AI provider?'),
            content: Text(
              'Your selected photo will be sent directly to $provider '
              'using your own API key to remove its background. Provider '
              'charges may apply. The original stays on this device. Continue?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _remove() async {
    final source = _source;
    if (source == null || _busy) return;
    if (!await _confirmUpload() || !mounted) return;
    setState(() {
      _busy = true;
      _result = null;
      _status = 'Removing background…';
    });
    try {
      final result = await _service.removeBackground(
        image: source,
        provider: _provider,
        consentGiven: true,
      );
      if (mounted) {
        setState(() {
          _result = result;
          _status = 'Background removal complete. PNG saved on this device.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _status =
              'Could not remove background. Check your API key, model access, '
              'billing, internet connection, and image format.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    final result = _result;
    if (result == null) return;
    await Share.shareXFiles(
      [XFile(result.path)],
      text: 'Background removed with PixelMitra',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Background Remover')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Remove image backgrounds',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a photo and let your connected AI provider isolate '
              'the main subject. The result is saved as a PNG.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AiProviderId>(
              initialValue: _provider,
              decoration: const InputDecoration(
                labelText: 'AI provider',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: AiProviderId.openAi,
                  child: Text('OpenAI'),
                ),
                DropdownMenuItem(
                  value: AiProviderId.gemini,
                  child: Text('Google Gemini'),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => _provider = value);
                    },
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickImage,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose photo'),
            ),
            if (_source != null) ...[
              const SizedBox(height: 16),
              const Text('Original photo'),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_source!, height: 240, fit: BoxFit.contain),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _source == null || _busy ? null : _remove,
              icon: const Icon(Icons.auto_fix_high),
              label: Text(_busy ? 'Please wait…' : 'Remove background'),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_result != null) ...[
              const SizedBox(height: 20),
              const Text('Result (PNG)'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                padding: const EdgeInsets.all(8),
                child: Image.file(_result!, height: 260, fit: BoxFit.contain),
              ),
              OutlinedButton.icon(
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: const Text('Share result'),
              ),
            ],
            if (_status != null) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_status!),
            ),
            const SizedBox(height: 16),
            const Text(
              'Privacy: your selected photo is uploaded only after you confirm. '
              'Requests go directly to your chosen provider and may incur '
              'charges. PixelMitra does not include AI credits.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      );
}
