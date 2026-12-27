import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/logging/log.dart';
import '../../data/providers.dart';

/// Incorrect-product report. Needs photos and one unedited unboxing video,
/// as the policy requires. Files go to the customer's private folder first.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  static const _maxVideoBytes = 50 * 1024 * 1024;

  final _reason = TextEditingController();
  final List<XFile> _photos = [];
  XFile? _video;
  bool _recordedVideo = false;
  bool _busy = false;
  String _progress = '';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1600);
    if (picked.isNotEmpty) setState(() => _photos.addAll(picked));
  }

  Future<void> _pickVideo(ImageSource source) async {
    final file = await ImagePicker().pickVideo(source: source, maxDuration: const Duration(minutes: 10));
    if (file == null) return;
    final size = await File(file.path).length();
    if (size > _maxVideoBytes) {
      _snack('The video is larger than 50 MB. Record a shorter continuous video.');
      return;
    }
    setState(() => _video = file);
  }

  Future<void> _submit() async {
    if (_reason.text.trim().length < 10) return _snack('Describe the problem in at least 10 characters.');
    if (_photos.isEmpty) return _snack('Add at least one photo.');
    if (_video == null) return _snack('Add the unboxing video.');
    if (!_recordedVideo) return _snack('Confirm that the video is a continuous, unedited recording.');

    setState(() {
      _busy = true;
      _progress = 'Uploading photos';
    });
    final repo = ref.read(returnsRepositoryProvider);
    try {
      final photoPaths = <String>[];
      for (final p in _photos) {
        final Uint8List bytes = await p.readAsBytes();
        photoPaths.add(await repo.uploadEvidence(bytes: bytes, extension: 'jpg', contentType: 'image/jpeg'));
      }
      setState(() => _progress = 'Uploading video');
      final videoBytes = await _video!.readAsBytes();
      final videoPath = await repo.uploadEvidence(bytes: videoBytes, extension: 'mp4', contentType: 'video/mp4');

      setState(() => _progress = 'Submitting report');
      await repo.submit(
        orderId: widget.orderId,
        reason: _reason.text.trim(),
        photoPaths: photoPaths,
        videoPath: videoPath,
      );
      if (mounted) {
        Navigator.pop(context);
        _snack('Report received. IOT KIT will verify it and contact you.');
      }
    } catch (e, s) {
      logError('submit return request', e, s);
      if (mounted) {
        final text = e.toString();
        _snack(text.contains('48-hour') ? 'The 48-hour reporting window has closed.' : 'The report was not sent. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Report a problem with your order', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Wrong, damaged or not good product, or any other reason. Report within 48 hours of delivery. Keep the product in its original condition.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reason,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Describe the problem'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickPhotos,
              icon: const Icon(Icons.photo_camera_back_outlined),
              label: Text(_photos.isEmpty ? 'Add photos' : 'Add more photos (${_photos.length} added)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _pickVideo(ImageSource.camera),
              icon: const Icon(Icons.videocam_outlined),
              label: Text(_video == null ? 'Record unboxing video' : 'Video added. Record again'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _pickVideo(ImageSource.gallery),
              icon: const Icon(Icons.video_library_outlined),
              label: const Text('Choose video from gallery'),
            ),
            const SizedBox(height: 4),
            Text(
              'The video must show the sealed package, the shipping label and Order ID, the full opening, and all items inside. Maximum 50 MB.',
              style: theme.textTheme.bodySmall,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _recordedVideo,
              onChanged: _busy ? null : (v) => setState(() => _recordedVideo = v ?? false),
              title: const Text('My video is one continuous, unedited recording of the opening.'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? _progress : 'Send report'),
            ),
          ],
        ),
      ),
    );
  }
}
