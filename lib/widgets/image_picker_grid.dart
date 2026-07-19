import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// A reusable grid for picking, previewing, and removing multiple images.
///
/// Handles two kinds of images at once:
/// - `existingImageUrls`: images already saved on the server (network URLs)
/// - newly picked images (in-memory bytes, not yet uploaded)
///
/// Callbacks report back:
/// - `onNewImagesChanged`: the current list of newly picked image bytes
/// - `onExistingImageRemoved`: a URL the user wants deleted from the server
class ImagePickerGrid extends StatefulWidget {
  final List<String> existingImageUrls;
  final ValueChanged<List<Uint8List>> onNewImagesChanged;
  final ValueChanged<String> onExistingImageRemoved;

  const ImagePickerGrid({
    super.key,
    this.existingImageUrls = const [],
    required this.onNewImagesChanged,
    required this.onExistingImageRemoved,
  });

  @override
  State<ImagePickerGrid> createState() => _ImagePickerGridState();
}

class _ImagePickerGridState extends State<ImagePickerGrid> {
  final List<Uint8List> _newImages = [];
  final List<String> _removedExistingUrls = [];

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage(imageQuality: 80);

    if (pickedFiles.isEmpty) return;

    for (final file in pickedFiles) {
      final bytes = await file.readAsBytes();
      _newImages.add(bytes);
    }

    widget.onNewImagesChanged(_newImages);
    setState(() {});
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
    });
    widget.onNewImagesChanged(_newImages);
  }

  void _removeExistingImage(String url) {
    setState(() {
      _removedExistingUrls.add(url);
    });
    widget.onExistingImageRemoved(url);
  }

  @override
  Widget build(BuildContext context) {
    final visibleExistingUrls = widget.existingImageUrls
        .where((url) => !_removedExistingUrls.contains(url))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Existing (already uploaded) images
            for (final url in visibleExistingUrls)
              _ImageTile(
                child: Image.network(url, fit: BoxFit.cover),
                onRemove: () => _removeExistingImage(url),
              ),

            // Newly picked (not yet uploaded) images
            for (int i = 0; i < _newImages.length; i++)
              _ImageTile(
                child: Image.memory(_newImages[i], fit: BoxFit.cover),
                onRemove: () => _removeNewImage(i),
              ),

            // Add button
            InkWell(
              onTap: _pickImages,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add_photo_alternate_outlined, size: 32),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ImageTile extends StatelessWidget {
  final Widget child;
  final VoidCallback onRemove;

  const _ImageTile({required this.child, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(width: 100, height: 100, child: child),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
