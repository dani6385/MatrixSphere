import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Centralized image picker helper for selecting photos from gallery or camera
/// across packages and apps.
class ImagePickerService {
  final ImagePicker _picker;

  ImagePickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Picks a single image from [source] (gallery or camera).
  Future<File?> pickSingleImage({
    ImageSource source = ImageSource.gallery,
    int imageQuality = 80,
    double? maxWidth,
    double? maxHeight,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (picked == null) return null;
      return File(picked.path);
    } catch (e, stack) {
      _logError('pickSingleImage($source)', e, stack);
      rethrow;
    }
  }

  /// Picks multiple images from gallery, limited to [maxImages] (default 5).
  Future<List<File>> pickMultipleImages({
    int maxImages = 5,
    int imageQuality = 80,
    double? maxWidth,
    double? maxHeight,
  }) async {
    if (maxImages <= 0) return <File>[];

    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (pickedFiles.isEmpty) return <File>[];

      return pickedFiles
          .take(maxImages)
          .map((xFile) => File(xFile.path))
          .toList();
    } catch (e, stack) {
      _logError('pickMultipleImages(maxImages: $maxImages)', e, stack);
      rethrow;
    }
  }

  /// Captures a single photo using the device camera.
  Future<File?> captureFromCamera({
    int imageQuality = 80,
    double? maxWidth,
    double? maxHeight,
  }) async {
    return pickSingleImage(
      source: ImageSource.camera,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }

  void _logError(String method, Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('[ImagePickerService] Error in $method: $error\n$stack');
    }
  }
}

/// Global instance to use across the app.
final imagePickerService = ImagePickerService();