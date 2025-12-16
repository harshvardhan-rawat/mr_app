import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// OPTIMIZED: Smaller default sizes for better memory usage
const int _defaultThumbnailSize = 200; // Good for list items
const int _defaultImageSize = 400; // Good for detail views

ImageProvider getUniversalImageProvider(String path,
    {int? width, int? height}) {
  ImageProvider provider;
  if (path.startsWith('assets/')) {
    provider = AssetImage(path);
  } else if (kIsWeb) {
    provider = NetworkImage(path);
  } else {
    provider = FileImage(File(path));
  }

  // Always resize file images to prevent memory issues
  if (path.startsWith('assets/') || kIsWeb) {
    if (width != null || height != null) {
      return ResizeImage(provider, width: width, height: height);
    }
    return provider;
  } else {
    // OPTIMIZED: Smaller default size for file images
    return ResizeImage(provider,
        width: width ?? _defaultImageSize, height: height ?? _defaultImageSize);
  }
}

Widget getUniversalImage(String path,
    {BoxFit fit = BoxFit.cover, int? cacheWidth, int? cacheHeight}) {
  if (path.startsWith('assets/')) {
    return Image.asset(path,
        fit: fit,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.image, color: Colors.grey)));
  }
  if (kIsWeb) {
    return Image.network(path,
        fit: fit,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.image_not_supported, color: Colors.grey)));
  } else {
    // OPTIMIZED: Smaller default cache size for file images
    return Image.file(File(path),
        fit: fit,
        cacheWidth: cacheWidth ?? _defaultThumbnailSize,
        cacheHeight: cacheHeight ?? _defaultThumbnailSize,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image, color: Colors.grey)));
  }
}

