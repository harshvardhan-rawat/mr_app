import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// A gallery-style image picker with album selection.
class InAppImagePicker extends StatefulWidget {
  final bool allowMultiple;

  const InAppImagePicker({super.key, this.allowMultiple = false});

  static Future<String?> pickSingleImage(BuildContext context) async {
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => const InAppImagePicker(allowMultiple: false),
        fullscreenDialog: true,
      ),
    );
    return result?.isNotEmpty == true ? result!.first : null;
  }

  static Future<List<String>?> pickMultipleImages(BuildContext context) async {
    return Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => const InAppImagePicker(allowMultiple: true),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  State<InAppImagePicker> createState() => _InAppImagePickerState();
}

class _Album {
  final String name;
  final String path;
  final List<_ImageItem> images;
  File? thumbnail;

  _Album({required this.name, required this.path, required this.images}) {
    if (images.isNotEmpty) {
      thumbnail = images.first.file;
    }
  }
}

// Store file with cached modification time for faster sorting
class _ImageItem {
  final File file;
  final DateTime modifiedTime;

  _ImageItem(this.file, this.modifiedTime);
}

class _InAppImagePickerState extends State<InAppImagePicker> {
  List<_Album> _albums = [];
  _Album? _selectedAlbum;
  Set<String> _selectedPaths = {}; // Changed to Set for O(1) lookups
  bool _loading = true;
  String? _error;

  final List<String> _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp'
  ];

  @override
  void initState() {
    super.initState();
    _initializeAndLoad();
  }

  Future<void> _initializeAndLoad() async {
    bool hasPermission = false;

    try {
      final storageStatus = await Permission.storage.request();
      if (storageStatus.isGranted) {
        hasPermission = true;
      } else {
        final photosStatus = await Permission.photos.request();
        hasPermission = photosStatus.isGranted || photosStatus.isLimited;
      }
    } catch (e) {
      debugPrint('Permission error: $e');
      hasPermission = true; // Try anyway
    }

    // The picker may have been closed while the permission prompt was showing
    if (!mounted) return;

    if (hasPermission) {
      await _loadAlbums();
    } else {
      setState(() {
        _loading = false;
        _error =
            'Storage permission required.\n\nPlease grant permission in Settings.';
      });
    }
  }

  Future<void> _loadAlbums() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final Map<String, List<_ImageItem>> albumMap = {};
      final Set<String> seenFilePaths =
          {}; // Track by filename to avoid duplicates

      // ONLY scan the main gallery folders - not entire storage
      // This matches what the native gallery shows
      final galleryFolders = [
        Directory('/storage/emulated/0/DCIM'),
        Directory('/storage/emulated/0/Pictures'),
        Directory('/storage/emulated/0/Camera'),
        Directory('/storage/emulated/0/Screenshots'),
      ];

      for (final dir in galleryFolders) {
        if (await dir.exists()) {
          await _scanDirectory(dir, albumMap, seenFilePaths, 0);
        }
      }

      // Convert to album list
      final albums = <_Album>[];

      // Create "All Photos" album - collect all unique images
      final allPhotosMap = <String, _ImageItem>{}; // path -> ImageItem
      for (final images in albumMap.values) {
        for (final item in images) {
          // Use full path as key to ensure uniqueness
          if (!allPhotosMap.containsKey(item.file.path)) {
            allPhotosMap[item.file.path] = item;
          }
        }
      }

      final allPhotos = allPhotosMap.values.toList();

      // Sort all photos by cached modification time (newest first) - O(n log n) with no IO
      allPhotos.sort((a, b) => b.modifiedTime.compareTo(a.modifiedTime));

      if (allPhotos.isNotEmpty) {
        albums.add(_Album(name: 'All Photos', path: '', images: allPhotos));
      }

      // Add individual albums
      for (final entry in albumMap.entries) {
        if (entry.value.isNotEmpty) {
          // Sort images in album by cached modification time
          entry.value.sort((a, b) => b.modifiedTime.compareTo(a.modifiedTime));

          final albumName = entry.key.split('/').last;
          albums.add(
              _Album(name: albumName, path: entry.key, images: entry.value));
        }
      }

      // Sort albums by image count (most images first, except All Photos)
      albums.sort((a, b) {
        if (a.name == 'All Photos') return -1;
        if (b.name == 'All Photos') return 1;
        return b.images.length.compareTo(a.images.length);
      });

      // The user may have closed the picker while photos were being scanned
      if (!mounted) return;
      setState(() {
        _albums = albums;
        _selectedAlbum = albums.isNotEmpty ? albums.first : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Error loading images: $e';
      });
    }
  }

  Future<void> _scanDirectory(
    Directory dir,
    Map<String, List<_ImageItem>> albumMap,
    Set<String> seenFilePaths,
    int depth,
  ) async {
    // Don't scan too deep or into Android system folders
    if (depth > 4) return;

    final dirName = dir.path.toLowerCase();
    if (dirName.contains('/android/') ||
        dirName.contains('/.') ||
        dirName.contains('/cache') ||
        dirName.contains('/thumbnails') ||
        dirName.contains('/.thumbnails')) {
      return;
    }

    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final ext = entity.path.toLowerCase();
          if (_imageExtensions.any((e) => ext.endsWith(e))) {
            // Use JUST FILENAME for duplicate detection
            // This prevents showing same image from different folders
            final fileName = entity.path.split('/').last.toLowerCase();

            if (!seenFilePaths.contains(fileName)) {
              seenFilePaths.add(fileName);

              // Get album name (parent folder)
              final albumPath = entity.parent.path;

              if (!albumMap.containsKey(albumPath)) {
                albumMap[albumPath] = [];
              }

              // Cache modification time during scan to avoid repeated IO later
              DateTime modTime;
              try {
                modTime = entity.statSync().modified;
              } catch (e) {
                modTime = DateTime.now();
              }

              albumMap[albumPath]!.add(_ImageItem(entity, modTime));
            }
          }
        } else if (entity is Directory) {
          await _scanDirectory(entity, albumMap, seenFilePaths, depth + 1);
        }
      }
    } catch (e) {
      // Skip directories we can't access
    }
  }

  void _toggleSelection(String path) {
    setState(() {
      if (_selectedPaths.contains(path)) {
        _selectedPaths.remove(path);
      } else {
        if (widget.allowMultiple) {
          _selectedPaths.add(path);
        } else {
          _selectedPaths = {path}; // Fix: Use Set literal
        }
      }
    });
  }

  Future<void> _confirmSelection() async {
    if (_selectedPaths.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );

    final List<String> savedPaths = [];
    const imagesFolderName = 'images';
    final selectedList = _selectedPaths.toList();
    int failed = 0;

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${appDir.path}/$imagesFolderName');
      await imagesDir.create(recursive: true);

      for (int i = 0; i < selectedList.length; i++) {
        try {
          final sourceFile = File(selectedList[i]);
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final ext = selectedList[i].split('.').last.toLowerCase();
          final fileName = 'picked_${timestamp}_$i.$ext';
          final newPath = '${imagesDir.path}/$fileName';

          await sourceFile.copy(newPath);
          // Save relative path: images/filename.ext
          savedPaths.add('$imagesFolderName/$fileName');
        } catch (e) {
          failed++;
          debugPrint('Error copying image: $e');
        }
      }
    } catch (e) {
      // Couldn't prepare the app's image folder: nothing was copied
      failed = selectedList.length;
      debugPrint('Error preparing image folder: $e');
    }

    if (!mounted) return;
    Navigator.pop(context); // Always close the loading dialog

    if (failed > 0) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(failed == selectedList.length
              ? "Couldn't add the selected photos."
              : "$failed of ${selectedList.length} photos couldn't be added.")));
    }
    if (savedPaths.isEmpty && failed > 0) return; // Stay open to retry

    Navigator.pop(context, savedPaths); // Return relative paths
  }

  void _showAlbumPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select Album',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _albums.length,
                itemBuilder: (ctx, index) {
                  final album = _albums[index];
                  final isSelected = album == _selectedAlbum;

                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: album.thumbnail != null
                            ? Image.file(
                                album.thumbnail!,
                                fit: BoxFit.cover,
                                // One dimension only keeps the aspect ratio
                                cacheWidth: 160,
                                errorBuilder: (_, __, ___) => Container(
                                  color: Colors.grey[800],
                                  child: const Icon(Icons.photo,
                                      color: Colors.grey),
                                ),
                              )
                            : Container(
                                color: Colors.grey[800],
                                child:
                                    const Icon(Icons.photo, color: Colors.grey),
                              ),
                      ),
                    ),
                    title: Text(
                      album.name,
                      style: TextStyle(
                        color: isSelected ? Colors.blue : Colors.white,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      '${album.images.length} photos',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle, color: Colors.blue)
                        : null,
                    onTap: () {
                      setState(() => _selectedAlbum = album);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1a1a1a),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: GestureDetector(
          onTap: _albums.length > 1 ? _showAlbumPicker : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedAlbum?.name ?? 'Photos',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              if (_albums.length > 1) ...[
                const SizedBox(width: 4),
                const Icon(Icons.arrow_drop_down,
                    size: 24, color: Colors.white),
              ],
            ],
          ),
        ),
        actions: [
          if (_selectedPaths.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _confirmSelection,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  widget.allowMultiple
                      ? 'Done (${_selectedPaths.length})'
                      : 'Done',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text('Scanning photos...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.folder_off, color: Colors.grey[600], size: 80),
              const SizedBox(height: 24),
              Text(_error!,
                  style: TextStyle(color: Colors.grey[400]),
                  textAlign: TextAlign.center),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _initializeAndLoad,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedAlbum == null || _selectedAlbum!.images.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined,
                color: Colors.grey[600], size: 80),
            const SizedBox(height: 24),
            Text('No photos found',
                style: TextStyle(color: Colors.grey[400], fontSize: 18)),
          ],
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 900 ? 6 : (screenWidth > 600 ? 5 : 4);

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: _selectedAlbum!.images.length,
      itemBuilder: (context, index) {
        final item = _selectedAlbum!.images[index];
        final filePath = item.file.path;
        final isSelected = _selectedPaths.contains(filePath);
        // For selection number, count how many selected items come before this one
        final selectionNumber =
            isSelected ? _selectedPaths.toList().indexOf(filePath) + 1 : 0;

        return GestureDetector(
          onTap: () => _toggleSelection(filePath),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                item.file,
                fit: BoxFit.cover,
                // One dimension only keeps the aspect ratio (no squashing)
                cacheWidth: 400,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey[850],
                  child: Icon(Icons.broken_image, color: Colors.grey[700]),
                ),
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: child,
                  );
                },
              ),
              if (isSelected)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.3),
                    border: Border.all(color: Colors.blue, width: 3),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.blue
                        : Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                          child: widget.allowMultiple
                              ? Text(
                                  '$selectionNumber',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : const Icon(Icons.check,
                                  color: Colors.white, size: 16),
                        )
                      : null,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
