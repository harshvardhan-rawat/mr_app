import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/reports_provider.dart';
import '../../utils.dart';

class SlideshowPlayer extends StatefulWidget {
  final VisualAid visualAid;
  final String doctorId; // NEW: For reliable report cleanup
  final String doctorName;
  final double? latitude;
  final double? longitude;
  const SlideshowPlayer(
      {required this.visualAid,
      required this.doctorId,
      required this.doctorName,
      this.latitude,
      this.longitude,
      super.key});
  @override
  State<SlideshowPlayer> createState() => _SlideshowPlayerState();
}

class _SlideshowPlayerState extends State<SlideshowPlayer> {
  late PageController _pageController;
  int _current = 0;
  late DateTime _startTime;

  // Controls visibility
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTime = DateTime.now();
    _startHideTimer();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _hideTimer?.cancel();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showControls = false);
      }
    });
  }

  void _onTap() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideTimer();
    }
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _finishPresentation() {
    final int duration = DateTime.now().difference(_startTime).inSeconds;

    // Local state for the dialog
    int rating = 0;
    bool promisedRx = false;
    final noteController = TextEditingController();

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return StatefulBuilder(builder: (context, setState) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: SingleChildScrollView(
                  child: Dialog(
                    insetPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                    child: Container(
                      width: MediaQuery.of(context).size.width,
                      constraints: const BoxConstraints(maxWidth: 500),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Visit Feedback",
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),

                          // Rating
                          const Text("Doctor Interest Level",
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              return IconButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                constraints: const BoxConstraints(),
                                onPressed: () =>
                                    setState(() => rating = index + 1),
                                icon: Icon(
                                  index < rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 30,
                                  color: Colors.amber,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 16),

                          // Prescription Toggle
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Promised Prescription?",
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                              Transform.scale(
                                scale: 0.8,
                                child: Switch(
                                  value: promisedRx,
                                  activeColor: const Color(0xFF5B58EB),
                                  onChanged: (val) =>
                                      setState(() => promisedRx = val),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Notes
                          TextField(
                            controller: noteController,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              labelText: "Quick Notes / Follow-up",
                              labelStyle: const TextStyle(fontSize: 13),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Colors.grey[100],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5B58EB),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                // Save Report
                                Provider.of<ReportsProvider>(context,
                                        listen: false)
                                    .addReport(CallReport(
                                  id: DateTime.now().toString(),
                                  doctorId:
                                      widget.doctorId, // NEW: Include doctorId
                                  doctorName: widget.doctorName,
                                  visualAidName: widget.visualAid.name,
                                  durationSeconds: duration,
                                  date: DateTime.now(),
                                  latitude: widget.latitude,
                                  longitude: widget.longitude,
                                  rating: rating,
                                  promisedPrescription: promisedRx,
                                  feedbackNotes: noteController.text.trim(),
                                ));

                                // Close Dialog
                                Navigator.pop(context);
                                // Close Player
                                Navigator.pop(context);
                              },
                              child: const Text("Submit Report",
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          });
        });
  }

  /// Get image provider with optional resizing for performance
  /// Uses smaller images for initial load, full quality when zooming
  ImageProvider _getImageProvider(String path, {bool fullQuality = false}) {
    ImageProvider provider;
    if (path.startsWith('assets/')) {
      provider = AssetImage(path);
    } else {
      // Resolve relative paths to absolute paths
      final resolvedPath = resolvePathSync(path);
      provider = FileImage(File(resolvedPath));
    }

    // For performance, use resized images unless full quality is needed
    // This dramatically reduces memory usage especially for large galleries
    if (!fullQuality && !path.startsWith('assets/')) {
      // Use screen-appropriate resolution for initial display
      // Full quality is loaded when user zooms in
      // Fit inside 1920x1080 keeping the slide's aspect ratio (no stretching)
      return fitResize(provider, width: 1920, height: 1080);
    }

    return provider;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _onTap,
        child: Stack(children: [
          // PhotoViewGallery handles zoom/pan/swipe seamlessly like native gallery
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (BuildContext context, int index) {
              return PhotoViewGalleryPageOptions(
                imageProvider:
                    _getImageProvider(widget.visualAid.slidePaths[index]),
                initialScale: PhotoViewComputedScale.contained,
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                heroAttributes: PhotoViewHeroAttributes(tag: 'slide_$index'),
                filterQuality: FilterQuality.high,
              );
            },
            itemCount: widget.visualAid.slidePaths.length,
            loadingBuilder: (context, event) => const Center(
              child: CircularProgressIndicator(color: Colors.white54),
            ),
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            pageController: _pageController,
            onPageChanged: (index) {
              setState(() {
                _current = index;
                _showControls = true;
              });
              _startHideTimer();
            },
          ),

          // Close button - top right (minimal, auto-hide)
          Positioned(
            top: 40,
            right: 16,
            child: AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: GestureDetector(
                  onTap: _finishPresentation,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Bottom slider - minimal, auto-hide
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (_current > 0) {
                                _goToPage(_current - 1);
                              }
                              _startHideTimer();
                            },
                            child: Icon(
                              Icons.chevron_left_rounded,
                              color: _current > 0
                                  ? Colors.white70
                                  : Colors.white24,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.visualAid.slideNames[_current],
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              if (_current <
                                  widget.visualAid.slidePaths.length - 1) {
                                _goToPage(_current + 1);
                              }
                              _startHideTimer();
                            },
                            child: Icon(
                              Icons.chevron_right_rounded,
                              color: _current <
                                      widget.visualAid.slidePaths.length - 1
                                  ? Colors.white70
                                  : Colors.white24,
                              size: 20,
                            ),
                          ),
                        ]),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
