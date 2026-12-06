import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/in_app_image_picker.dart';
import '../utils.dart';

/// A helper class for safely picking images.
/// Uses an in-app picker to avoid Android killing the app.
class ImageHelper {
  /// Initialize (no-op for compatibility)
  static Future<void> initialize() async {}

  /// Pick a single image using the in-app picker.
  /// IMPORTANT: Requires a BuildContext!
  static Future<String?> pickAndSaveImageWithContext(
    BuildContext context, {
    String? prefix,
  }) async {
    try {
      final result = await InAppImagePicker.pickSingleImage(context);

      if (result == null) return null;

      // Image is already copied to app storage by InAppImagePicker
      return result;
    } catch (e) {
      debugPrint('ImageHelper.pickAndSaveImageWithContext error: $e');
      return null;
    }
  }

  /// Pick multiple images using the in-app picker.
  /// IMPORTANT: Requires a BuildContext!
  static Future<List<String>> pickMultipleAndSaveImagesWithContext(
    BuildContext context, {
    String? prefix,
  }) async {
    try {
      final result = await InAppImagePicker.pickMultipleImages(context);

      if (result == null || result.isEmpty) return [];

      // Images are already copied to app storage by InAppImagePicker
      return result;
    } catch (e) {
      debugPrint('ImageHelper.pickMultipleAndSaveImagesWithContext error: $e');
      return [];
    }
  }

  /// Legacy method - now just calls the context version
  /// NOTE: This won't work without context, kept for compatibility
  static Future<String?> pickAndSaveImage({String? prefix}) async {
    debugPrint(
        'WARNING: pickAndSaveImage called without context. Use pickAndSaveImageWithContext instead.');
    return null;
  }

  /// Legacy method - now just calls the context version
  /// NOTE: This won't work without context, kept for compatibility
  static Future<List<String>> pickMultipleAndSaveImages(
      {String? prefix}) async {
    debugPrint(
        'WARNING: pickMultipleAndSaveImages called without context. Use pickMultipleAndSaveImagesWithContext instead.');
    return [];
  }

  /// Check for recovered images (stub for compatibility)
  static Future<List<String>?> retrieveLostImages() async {
    return null;
  }

  /// Delete an image from app storage.
  /// Files outside the app's own storage (assets, network images, or files
  /// elsewhere on the device) are never deleted.
  static Future<void> deleteImage(String? path) async {
    if (path == null || path.isEmpty) return;
    if (path.startsWith('assets/') || path.startsWith('http')) return;

    try {
      final File file = await getResolvedFile(path);
      if (!await isInAppStorage(file)) {
        debugPrint('Not deleting file outside app storage: ${file.path}');
        return;
      }
      if (await file.exists()) {
        await file.delete();
        debugPrint('Deleted image: ${file.path}');
      }
    } catch (e) {
      debugPrint('ImageHelper.deleteImage error: $e');
    }
  }
}
