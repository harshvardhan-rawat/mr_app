import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

ImageProvider getUniversalImageProvider(String path) {
  if (kIsWeb) return NetworkImage(path);
  return FileImage(File(path));
}

Widget getUniversalImage(String path, {BoxFit fit = BoxFit.cover}) {
  if (path.startsWith('assets/')) {
    return Image.asset(path,
        fit: fit,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: Icon(Icons.image, color: Colors.grey)));
  }
  if (kIsWeb) {
    return Image.network(path,
        fit: fit,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: Icon(Icons.image_not_supported, color: Colors.grey)));
  } else {
    return Image.file(File(path),
        fit: fit,
        errorBuilder: (c, e, s) => Container(
            color: Colors.grey.shade200,
            child: Icon(Icons.broken_image, color: Colors.grey)));
  }
}
