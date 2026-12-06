import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// OPTIMIZED: Smaller default sizes for better memory usage
const int _defaultThumbnailSize = 200; // Good for list items
const int _defaultImageSize = 400; // Good for detail views

/// Global storage of the app documents directory to avoid repeated async calls
String? _appDocPath;

/// Initialize the path helper - call this in main()
Future<void> initPathHelper() async {
  _appDocPath = (await getApplicationDocumentsDirectory()).path;
}

Future<File> getResolvedFile(String path) async {
  if (path.isEmpty) return File('');
  if (path.startsWith('assets/') || path.startsWith('http')) {
    return File(path);
  }

  _appDocPath ??= (await getApplicationDocumentsDirectory()).path;

  // If it's already an absolute path (legacy)
  if (path.startsWith('/') || path.contains(':\\') || path.contains(':/')) {
    final file = File(path);
    if (await file.exists()) {
      return file;
    }

    // Attempt repair: If path contains '/images/' or '/app_flutter/images/'
    // Legacy Android path: /data/user/0/com.something/app_flutter/images/...
    if (path.contains('images')) {
      final parts = path.split('images');
      if (parts.length > 1) {
        final fileName = parts.last.replaceAll('\\', '/').split('/').last;
        final repairedFile = File(p.join(_appDocPath!, 'images', fileName));
        if (await repairedFile.exists()) {
          debugPrint('Repaired legacy path: $path -> ${repairedFile.path}');
          return repairedFile;
        }
      }
    }
    return file;
  }

  // It's a relative path, resolve it
  return File(p.join(_appDocPath!, path));
}

/// True only for files inside this app's own documents folder.
/// Used to make sure the app never deletes files it doesn't own
/// (bundled assets, network images, or files elsewhere on the device).
Future<bool> isInAppStorage(File file) async {
  _appDocPath ??= (await getApplicationDocumentsDirectory()).path;
  return p.isWithin(p.normalize(_appDocPath!), p.normalize(file.absolute.path));
}

/// A synchronous version of path resolution.
/// Works best if initPathHelper() was called at startup.
String resolvePathSync(String path) {
  if (path.isEmpty) return '';
  if (path.startsWith('assets/') ||
      path.startsWith('http') ||
      path.startsWith('/') ||
      path.contains(':\\') ||
      path.contains(':/')) {
    return path;
  }

  if (_appDocPath != null) {
    return p.join(_appDocPath!, path);
  }

  return path;
}

ImageProvider getUniversalImageProvider(String path,
    {int? width, int? height}) {
  final resolvedPath = resolvePathSync(path);
  ImageProvider provider;
  if (resolvedPath.startsWith('assets/')) {
    provider = AssetImage(resolvedPath);
  } else if (kIsWeb || resolvedPath.startsWith('http')) {
    provider = NetworkImage(resolvedPath);
  } else {
    provider = FileImage(File(resolvedPath));
  }

  // Always resize file images to prevent memory issues
  if (resolvedPath.startsWith('assets/') ||
      kIsWeb ||
      resolvedPath.startsWith('http')) {
    return fitResize(provider, width: width, height: height);
  } else {
    return fitResize(provider,
        width: width ?? _defaultImageSize, height: height ?? _defaultImageSize);
  }
}

/// Downscales [provider] so it fits inside [width] x [height] while keeping
/// the picture's own aspect ratio (no stretching or squashing).
/// Small images are never upscaled. Returns [provider] unchanged when no
/// size is given.
ImageProvider fitResize(ImageProvider provider, {int? width, int? height}) {
  if (width == null && height == null) return provider;
  return ResizeImage(provider,
      width: width, height: height, policy: ResizeImagePolicy.fit);
}

Widget getUniversalImage(String path,
    {BoxFit fit = BoxFit.cover, int? cacheWidth, int? cacheHeight}) {
  if (path.startsWith('assets/')) {
    return Image(
        image: fitResize(AssetImage(path),
            width: cacheWidth, height: cacheHeight),
        fit: fit,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.image, color: Colors.grey)));
  }

  if (kIsWeb || path.startsWith('http')) {
    return Image(
        image: fitResize(NetworkImage(path),
            width: cacheWidth, height: cacheHeight),
        fit: fit,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.image_not_supported, color: Colors.grey)));
  }

  // For local files, we use a FutureBuilder to resolve the path if it's relative
  return FutureBuilder<File>(
      future: getResolvedFile(path),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(color: Colors.grey.shade100);
        }
        return Image(
            image: fitResize(FileImage(snapshot.data!),
                width: cacheWidth ?? _defaultThumbnailSize,
                height: cacheHeight ?? _defaultThumbnailSize),
            fit: fit,
            errorBuilder: (c, e, s) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image, color: Colors.grey)));
      });
}
