import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui'; // Required for ImageFilter
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';

// FIREBASE PACKAGES
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import 'firebase_options.dart';

// ==================== 1. UI HELPERS ====================

ImageProvider getUniversalImageProvider(String path) {
  if (kIsWeb) return NetworkImage(path);
  return FileImage(File(path));
}

Widget getUniversalImage(String path, {BoxFit fit = BoxFit.cover}) {
  if (kIsWeb) {
    return Image.network(path, fit: fit, errorBuilder: (c, e, s) => Container(color: Colors.grey.shade200, child: Icon(Icons.image_not_supported, color: Colors.grey)));
  } else {
    return Image.file(File(path), fit: fit, errorBuilder: (c, e, s) => Container(color: Colors.grey.shade200, child: Icon(Icons.broken_image, color: Colors.grey)));
  }
}

// --- FADE ROUTE ANIMATION ---
class FadeRoute extends PageRouteBuilder {
  final Widget page;
  FadeRoute({required this.page})
      : super(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      var curve = Curves.easeOutQuint;
      var fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: animation, curve: curve));
      var scaleAnimation = Tween(begin: 0.98, end: 1.0).animate(CurvedAnimation(parent: animation, curve: curve));
      return FadeTransition(
        opacity: fadeAnimation,
        child: ScaleTransition(scale: scaleAnimation, child: child),
      );
    },
    transitionDuration: const Duration(milliseconds: 600),
  );
}

// ==================== 2. ANIMATIONS & WIDGETS ====================

// --- BACKGROUND MESH GRADIENT (Fixed for Glass Visibility) ---
class MeshGradientBackground extends StatelessWidget {
  const MeshGradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FA), // Neutral base
      child: Stack(
        children: [
          // Soft Blue Orb
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 600,
              height: 600,
              decoration: BoxDecoration(
                color: const Color(0xFFBBDEFB).withOpacity(0.4),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(blurRadius: 120, color: const Color(0xFFBBDEFB).withOpacity(0.4))],
              ),
            ),
          ),
          // Soft Purple Orb (Bottom Right)
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 600,
              height: 600,
              decoration: BoxDecoration(
                color: const Color(0xFFE1BEE7).withOpacity(0.4),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(blurRadius: 120, color: const Color(0xFFE1BEE7).withOpacity(0.4))],
              ),
            ),
          ),
          // Overlay to smooth it out
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
            child: Container(color: Colors.transparent),
          ),
        ],
      ),
    );
  }
}

// --- PULSE ICON ---
class PulseIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;
  const PulseIcon({super.key, required this.icon, required this.color, required this.size});
  @override State<PulseIcon> createState() => _PulseIconState();
}
class _PulseIconState extends State<PulseIcon> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override void initState() { super.initState(); _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true); }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.15).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Icon(widget.icon, color: widget.color, size: widget.size),
    );
  }
}

// --- NEW: GLASS USER BADGE (True iOS Style with Soft Shadow) ---
class GlassUserBadge extends StatelessWidget {
  final String name;
  final String? imagePath;
  // Remove onTap callback to let parent handle it

  const GlassUserBadge({super.key, required this.name, this.imagePath});

  @override
  Widget build(BuildContext context) {
    // Removed InkWell to allow clicks to pass through to PopupMenuButton
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.only(left: 4, right: 16, top: 4, bottom: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.25), // Slightly more visible
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
            boxShadow: [
              // Soft, realistic drop shadow
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: -4,
              )
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white.withOpacity(0.8),
                backgroundImage: imagePath != null ? getUniversalImageProvider(imagePath!) : null,
                child: imagePath == null ? const Icon(Icons.person, color: Colors.grey, size: 18) : null,
              ),
              const SizedBox(width: 10),
              Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF1A1F36))),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF1A1F36))
            ],
          ),
        ),
      ),
    );
  }
}

// --- ANIMATED SEARCH FIELD (Maximized Width & Glowing Border) ---
class AnimatedSearchField extends StatefulWidget {
  final Function(String) onChanged;
  const AnimatedSearchField({super.key, required this.onChanged});
  @override State<AnimatedSearchField> createState() => _AnimatedSearchFieldState();
}
class _AnimatedSearchFieldState extends State<AnimatedSearchField> {
  final FocusNode _focus = FocusNode();
  bool _hasFocus = false;
  @override void initState() { super.initState(); _focus.addListener(() => setState(() => _hasFocus = _focus.hasFocus)); }
  @override void dispose() { _focus.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          // Minimized padding to allow max width
          padding: const EdgeInsets.symmetric(horizontal: 16),
          height: 45,
          transform: Matrix4.identity()..scale(_hasFocus ? 1.01 : 1.0),
          decoration: BoxDecoration(
            // Glassy look: Transparent white when inactive, solid white when active
            color: _hasFocus ? Colors.white : Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            // GLOWING EFFECT instead of solid border
            boxShadow: _hasFocus
                ? [
              BoxShadow(
                  color: const Color(0xFF4E5AE8).withOpacity(0.4), // Blue Glow
                  blurRadius: 12,
                  spreadRadius: 1,
                  offset: const Offset(0, 0)
              )
            ]
                : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
            // Transparent border to keep size consistent
            border: Border.all(color: _hasFocus ? Colors.white.withOpacity(0.5) : Colors.white.withOpacity(0.3), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: _hasFocus ? const Color(0xFF4E5AE8) : Colors.grey.shade600),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  focusNode: _focus,
                  onChanged: widget.onChanged,
                  decoration: InputDecoration(
                      hintText: "Search for Doctor...",
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.grey.shade600)
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- STAGGERED ANIMATION ---
class StaggeredItem extends StatefulWidget {
  final int index;
  final Widget child;
  final Duration? duration;
  const StaggeredItem({super.key, required this.index, required this.child, this.duration});
  @override State<StaggeredItem> createState() => _StaggeredItemState();
}
class _StaggeredItemState extends State<StaggeredItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller; late Animation<Offset> _offset; late Animation<double> _fade;
  @override void initState() { super.initState();
  _controller = AnimationController(duration: widget.duration ?? const Duration(milliseconds: 800), vsync: this);
  _offset = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuint));
  _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
  Future.delayed(Duration(milliseconds: widget.index * 50), () { if(mounted) _controller.forward(); });
  }
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) { return FadeTransition(opacity: _fade, child: SlideTransition(position: _offset, child: widget.child)); }
}

// --- HOVER CARD ---
class HoverCard extends StatefulWidget {
  final Widget child; final VoidCallback? onTap;
  const HoverCard({super.key, required this.child, this.onTap});
  @override State<HoverCard> createState() => _HoverCardState();
}
class _HoverCardState extends State<HoverCard> {
  bool _isHovered = false;
  @override Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()..scale(_isHovered ? 1.01 : 1.0),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8), // Glassy cards
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                // Enhanced soft shadow
                BoxShadow(color: _isHovered ? const Color(0xFF4E5AE8).withOpacity(0.15) : Colors.black.withOpacity(0.05), blurRadius: _isHovered ? 25 : 15, offset: const Offset(0, 8), spreadRadius: -2)
              ]
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// --- DOCTOR SUMMARY CARD (Glow Shadow) ---
class DoctorSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;

  const DoctorSummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          // Colored glow shadow
          boxShadow: [BoxShadow(color: gradientColors.last.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -2)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// --- STAT CARD (Standard) ---
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final int? countValue;
  final String countSuffix;
  final IconData icon;
  final Color color;

  const StatCard({super.key, required this.title, required this.value, this.countValue, this.countSuffix = "", required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFF1A1F36).withOpacity(0.06), blurRadius: 24, offset: const Offset(0, 12), spreadRadius: -4)]
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(right: -10, top: -10, child: Icon(icon, size: 90, color: color.withOpacity(0.08))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(children: [Icon(icon, color: color, size: 18), const SizedBox(width: 8), Expanded(child: Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)))]),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: countValue != null
                        ? TweenAnimationBuilder<int>(tween: IntTween(begin: 0, end: countValue!), duration: const Duration(milliseconds: 1500), curve: Curves.easeOutExpo, builder: (context, val, child) { return Text("$val$countSuffix", style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 28, color: Color(0xFF1A1F36))); })
                        : Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 28, color: Color(0xFF1A1F36))),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- CRM STAT CARD (Reduced Size - 120px) ---
class CRMStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color textColor;

  const CRMStatCard({super.key, required this.title, required this.value, required this.subtitle, required this.icon, required this.color, this.textColor = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        // FIXED: Set height to 120 to match user request (Smaller cards)
        height: 120,
        padding: const EdgeInsets.all(16), // Slightly reduced padding
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -2)]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(title, overflow: TextOverflow.ellipsis, style: TextStyle(color: textColor.withOpacity(0.9), fontSize: 13, fontWeight: FontWeight.w600))), Icon(icon, color: textColor.withOpacity(0.8), size: 20)]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.bold))),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textColor.withOpacity(0.8), fontSize: 11))
            ])
          ],
        ),
      ),
    );
  }
}

// --- SIMPLE BAR CHART ---
class SimpleBarChart extends StatelessWidget {
  final List<int> values;
  const SimpleBarChart({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox();
    int maxVal = values.reduce(max);
    if(maxVal == 0) maxVal = 1;

    final today = DateTime.now();
    final List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final List<String> labels = List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      return weekDays[date.weekday - 1];
    });

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Activity Trend", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (index) {
                final v = values[index];
                final isToday = index == 6;
                final targetHeight = (v / maxVal) * 120;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: "$v Presentations on ${labels[index]}",
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            width: 24,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          // ANIMATED BAR GROWTH
                          TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: targetHeight),
                              duration: Duration(milliseconds: 1200 + (index * 100)), // Staggered duration
                              curve: Curves.elasticOut, // BOUNCY EFFECT
                              builder: (context, height, child) {
                                return Container(
                                  width: 24,
                                  height: height,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isToday
                                          ? [const Color(0xFF4E5AE8), const Color(0xFF80D8FF)]
                                          : [Colors.grey.shade300, Colors.grey.shade400],
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: isToday
                                        ? [BoxShadow(color: const Color(0xFF4E5AE8).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))]
                                        : [],
                                  ),
                                );
                              }
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                        labels[index],
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isToday ? const Color(0xFF4E5AE8) : Colors.grey.shade400
                        )
                    ),
                  ],
                );
              }),
            ),
          )
        ],
      ),
    );
  }
}

class AnimatedGradientBox extends StatefulWidget {
  const AnimatedGradientBox({super.key});
  @override State<AnimatedGradientBox> createState() => _AnimatedGradientBoxState();
}

class _AnimatedGradientBoxState extends State<AnimatedGradientBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Alignment> _top;
  late Animation<Alignment> _bottom;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
    _top = TweenSequence<Alignment>([TweenSequenceItem(tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft), weight: 1)]).animate(_controller);
    _bottom = TweenSequence<Alignment>([TweenSequenceItem(tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight), weight: 1), TweenSequenceItem(tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight), weight: 1)]).animate(_controller);
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(gradient: LinearGradient(colors: const [Color(0xFF3F51B5), Color(0xFF9C27B0), Color(0xFF00BCD4)], begin: _top.value, end: _bottom.value)),
        child: Stack(
          children: [
            Align(alignment: Alignment.topLeft, child: Icon(Icons.auto_awesome, color: Colors.white.withOpacity(0.8), size: 60)),
            Align(
              alignment: Alignment.bottomLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StaggeredItem(index: 0, child: Text("Visual Pro", style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 16),
                  StaggeredItem(index: 1, child: Text("Your personal hub for seamless detailing.", style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 18, height: 1.5))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== 3. DATA MODELS & STATE ====================

class CallReport {
  final String id; final String doctorName; final String visualAidName; final DateTime date; final int durationSeconds; final double? latitude; final double? longitude;
  CallReport({required this.id, required this.doctorName, required this.visualAidName, required this.date, required this.durationSeconds, this.latitude, this.longitude});
  Map<String, dynamic> toJson() => {'id': id, 'doctorName': doctorName, 'visualAidName': visualAidName, 'date': date.toIso8601String(), 'durationSeconds': durationSeconds, 'latitude': latitude, 'longitude': longitude};
  factory CallReport.fromJson(Map<String, dynamic> json) => CallReport(id: json['id'], doctorName: json['doctorName'], visualAidName: json['visualAidName'], date: DateTime.parse(json['date']), durationSeconds: json['durationSeconds'], latitude: json['latitude'], longitude: json['longitude']);
}
class VisualAid { final String id; final String name; final List<String> slidePaths; final List<String> slideNames; VisualAid({required this.id, required this.name, required this.slidePaths, required this.slideNames}); Map<String, dynamic> toJson() => {'id': id, 'name': name, 'slidePaths': slidePaths, 'slideNames': slideNames}; factory VisualAid.fromJson(Map<String, dynamic> json) { var paths = List<String>.from(json['slidePaths']); var names = json['slideNames'] != null ? List<String>.from(json['slideNames']) : List.generate(paths.length, (i) => "Slide ${i + 1}"); return VisualAid(id: json['id'], name: json['name'], slidePaths: paths, slideNames: names); } }
class Doctor { final String id; final String name; final List<VisualAid> visualAids; Doctor({required this.id, required this.name, this.visualAids = const []}); Map<String, dynamic> toJson() => {'id': id, 'name': name, 'visualAids': visualAids.map((v) => v.toJson()).toList()}; factory Doctor.fromJson(Map<String, dynamic> json) => Doctor(id: json['id'], name: json['name'], visualAids: (json['visualAids'] as List).map((v) => VisualAid.fromJson(v)).toList()); }
class Category { final String id; final String name; final List<Doctor> doctors; Category({required this.id, required this.name, this.doctors = const []}); Map<String, dynamic> toJson() => {'id': id, 'name': name, 'doctors': doctors.map((d) => d.toJson()).toList()}; factory Category.fromJson(Map<String, dynamic> json) => Category(id: json['id'], name: json['name'], doctors: (json['doctors'] as List).map((d) => Doctor.fromJson(d)).toList()); }

class AppState extends ChangeNotifier {
  List<Category> _categories = [];
  List<CallReport> _reports = [];
  String _companyName = "Visual Pro";
  String? _companyLogoPath;
  final ImagePicker _picker = ImagePicker();
  String _currentView = 'dashboard';
  String? _selectedCategoryId;
  String _searchQuery = "";
  bool _isLoadingData = true;

  List<Category> get categories => _categories;
  List<CallReport> get reports => _reports;
  String get companyName => _companyName;
  String? get companyLogoPath => _companyLogoPath;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;
  String get currentView => _currentView;
  bool get isLoadingData => _isLoadingData;

  AppState() { _loadData(); }

  void setView(String view) { _currentView = view; notifyListeners(); }
  void selectCategory(String id) { _selectedCategoryId = id; _searchQuery = ""; notifyListeners(); }
  void setSearchQuery(String query) { _searchQuery = query; notifyListeners(); }

  int get totalDoctors => _categories.fold(0, (sum, cat) => sum + cat.doctors.length);
  int get totalReports => _reports.length;
  String get avgDuration { if (_reports.isEmpty) return "0s"; int total = _reports.fold(0, (sum, r) => sum + r.durationSeconds); return "${(total / _reports.length).toStringAsFixed(0)}s"; }

  Future<void> _saveData() async { final prefs = await SharedPreferences.getInstance(); await prefs.setString('mr_app_data', jsonEncode(_categories.map((c) => c.toJson()).toList())); await prefs.setString('mr_app_reports', jsonEncode(_reports.map((r) => r.toJson()).toList())); await prefs.setString('mr_company_name', _companyName); if(_companyLogoPath != null) await prefs.setString('mr_company_logo', _companyLogoPath!); }

  Future<void> _loadData() async {
    await Future.delayed(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    final String? encodedData = prefs.getString('mr_app_data');
    if (encodedData != null) { _categories = (jsonDecode(encodedData) as List).map((json) => Category.fromJson(json)).toList(); } else {
      _categories = [
        Category(id: '1', name: 'Orthopedic', doctors: [Doctor(id: 'd1', name: 'Dr. Rakesh Sharma', visualAids: [VisualAid(id: 'v1', name: 'Knee Replacement', slidePaths: [], slideNames: [])]), Doctor(id: 'd2', name: 'Dr. Anjali Gupta', visualAids: [])]),
        Category(id: '2', name: 'Cardiologic', doctors: [Doctor(id: 'd3', name: 'Dr. Mahesh Kumar', visualAids: [])]),
      ];
    }
    if (_categories.isNotEmpty) _selectedCategoryId = _categories.first.id;
    final String? encodedReports = prefs.getString('mr_app_reports');
    if (encodedReports != null) { _reports = (jsonDecode(encodedReports) as List).map((json) => CallReport.fromJson(json)).toList(); _reports.sort((a, b) => b.date.compareTo(a.date)); } else {
      _reports = [CallReport(id: 'r1', doctorName: 'Dr. Rakesh Sharma', visualAidName: 'Knee Replacement', date: DateTime.now().subtract(const Duration(days: 1)), durationSeconds: 125, latitude: 19.0760, longitude: 72.8777)];
    }
    _companyName = prefs.getString('mr_company_name') ?? "Visual Pro"; _companyLogoPath = prefs.getString('mr_company_logo'); _isLoadingData = false; notifyListeners();
  }

  // --- CRUD OPERATIONS ---
  Future<void> updateCompanyLogo() async { final XFile? image = await _picker.pickImage(source: ImageSource.gallery); if (image != null) { _companyLogoPath = image.path; _saveData(); notifyListeners(); } }
  void updateCompanyName(String newName) { _companyName = newName; _saveData(); notifyListeners(); }
  void addReport(String doctorName, String visualAidName, int durationSeconds, {double? lat, double? lng}) { _reports.insert(0, CallReport(id: DateTime.now().toString(), doctorName: doctorName, visualAidName: visualAidName, date: DateTime.now(), durationSeconds: durationSeconds, latitude: lat, longitude: lng)); _saveData(); notifyListeners(); }
  void clearReports() { _reports.clear(); _saveData(); notifyListeners(); }
  void addCategory(String name) { _categories.add(Category(id: DateTime.now().toString(), name: name, doctors: [])); _saveData(); notifyListeners(); }
  void removeCategory(String id) { _categories.removeWhere((cat) => cat.id == id); if(_selectedCategoryId == id && _categories.isNotEmpty) _selectedCategoryId = _categories.first.id; _saveData(); notifyListeners(); }
  void renameCategory(String id, String newName) { int index = _categories.indexWhere((cat) => cat.id == id); if(index != -1) { _categories[index] = Category(id: _categories[index].id, name: newName, doctors: _categories[index].doctors); _saveData(); notifyListeners(); } }
  void addDoctor(String categoryId, String doctorName) { String finalName = doctorName.trim(); if (!finalName.toLowerCase().startsWith("dr.") && !finalName.toLowerCase().startsWith("dr ")) { finalName = "Dr. $finalName"; } int index = _categories.indexWhere((cat) => cat.id == categoryId); if (index != -1) { _categories[index].doctors.add(Doctor(id: DateTime.now().toString(), name: finalName, visualAids: [])); _saveData(); notifyListeners(); } }
  void removeDoctor(String categoryId, String doctorId) { int index = _categories.indexWhere((cat) => cat.id == categoryId); if (index != -1) { _categories[index].doctors.removeWhere((doc) => doc.id == doctorId); _saveData(); notifyListeners(); } }
  void renameDoctor(String categoryId, String doctorId, String newName) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { int docIndex = _categories[catIndex].doctors.indexWhere((d) => d.id == doctorId); if(docIndex != -1) { String finalName = newName.trim(); if (!finalName.toLowerCase().startsWith("dr.") && !finalName.toLowerCase().startsWith("dr ")) { finalName = "Dr. $finalName"; } Doctor oldDoc = _categories[catIndex].doctors[docIndex]; _categories[catIndex].doctors[docIndex] = Doctor(id: oldDoc.id, name: finalName, visualAids: oldDoc.visualAids); _saveData(); notifyListeners(); } } }
  void addVisualAid(String categoryId, String doctorId, String aidName) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); doc.visualAids.add(VisualAid(id: DateTime.now().toString(), name: aidName, slidePaths: [], slideNames: [])); _saveData(); notifyListeners(); } }
  void removeVisualAid(String categoryId, String doctorId, String aidId) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); doc.visualAids.removeWhere((aid) => aid.id == aidId); _saveData(); notifyListeners(); } }
  Future<void> addSlide(String categoryId, String doctorId, String visualAidId) async { final List<XFile> images = await _picker.pickMultiImage(); if (images.isNotEmpty) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); for (var image in images) { aid.slidePaths.add(image.path); aid.slideNames.add("Slide ${aid.slidePaths.length}"); } _saveData(); notifyListeners(); } } }
  void removeSlide(String categoryId, String doctorId, String visualAidId, int slideIndex) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); if (aid.slidePaths.isNotEmpty) { aid.slidePaths.removeAt(slideIndex); aid.slideNames.removeAt(slideIndex); _saveData(); notifyListeners(); } } }
  void swapSlides(String categoryId, String doctorId, String visualAidId, int index1, int index2) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); final String tempPath = aid.slidePaths[index1]; aid.slidePaths[index1] = aid.slidePaths[index2]; aid.slidePaths[index2] = tempPath; final String tempName = aid.slideNames[index1]; aid.slideNames[index1] = aid.slideNames[index2]; aid.slideNames[index2] = tempName; _saveData(); notifyListeners(); } }
  void renameSlide(String categoryId, String doctorId, String visualAidId, int slideIndex, String newName) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); aid.slideNames[slideIndex] = newName; _saveData(); notifyListeners(); } }
}

// ==================== 4. MAIN ENTRY ====================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(ChangeNotifierProvider(create: (context) => AppState(), child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Visual Pro CRM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4E5AE8)),
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
      ),
      home: const SplashScreen(),
    );
  }
}

// ==================== 5. SCREENS ====================

// --- A. SPLASH SCREEN ---
class SplashScreen extends StatefulWidget { const SplashScreen({super.key}); @override State<SplashScreen> createState() => _SplashScreenState(); }
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller; late Animation<double> _animation;
  @override void initState() { super.initState(); _controller = AnimationController(duration: const Duration(seconds: 2), vsync: this); _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn); _controller.addStatusListener((status) { if (status == AnimationStatus.completed) Timer(const Duration(seconds: 3), () { if (mounted) Navigator.pushReplacement(context, FadeRoute(page: const LoginScreen())); }); }); _controller.forward(); }
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) { return Scaffold(backgroundColor: Colors.white, body: Center(child: FadeTransition(opacity: _animation, child: getUniversalImage('assets/logo.png', fit: BoxFit.contain)))); }
}

class AuthService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Future<String> getDeviceId() async { final prefs = await SharedPreferences.getInstance(); String? deviceId = prefs.getString('device_unique_id'); if (deviceId == null) { deviceId = const Uuid().v4(); await prefs.setString('device_unique_id', deviceId); } return deviceId; }
  Future<String?> loginWithCode(String code) async { try { final String deviceId = await getDeviceId(); final QuerySnapshot result = await _db.collection('access_codes').where('code', isEqualTo: code).limit(1).get(); if (result.docs.isEmpty) return "Invalid Access Code."; final DocumentSnapshot doc = result.docs.first; final data = doc.data() as Map<String, dynamic>; final bool isActive = data['is_active'] ?? false; final String currentDevice = data['current_device_id'] ?? ""; if (isActive && currentDevice != deviceId) return "Code active on another device."; await _db.collection('access_codes').doc(doc.id).update({'is_active': true, 'current_device_id': deviceId, 'last_login': FieldValue.serverTimestamp()}); final prefs = await SharedPreferences.getInstance(); await prefs.setString('user_code', code); return null; } catch (e) { return "Connection Error."; } }
  Future<void> logout() async { final prefs = await SharedPreferences.getInstance(); final String? code = prefs.getString('user_code'); if (code != null) { final QuerySnapshot result = await _db.collection('access_codes').where('code', isEqualTo: code).limit(1).get(); if (result.docs.isNotEmpty) { await _db.collection('access_codes').doc(result.docs.first.id).update({'is_active': false, 'current_device_id': ""}); } await prefs.clear(); } }
}

// --- B. LOGIN SCREEN ---
class LoginScreen extends StatefulWidget { const LoginScreen({super.key}); @override State<LoginScreen> createState() => _LoginScreenState(); }
class _LoginScreenState extends State<LoginScreen> {
  final _codeController = TextEditingController(); final _formKey = GlobalKey<FormState>(); final AuthService _authService = AuthService(); bool _isLoading = false; String? _errorMessage;
  void _attemptLogin() async { if (_formKey.currentState!.validate()) { setState(() { _isLoading = true; _errorMessage = null; }); String? error = await _authService.loginWithCode(_codeController.text.trim()); setState(() { _isLoading = false; }); if (error == null) { if (mounted) Navigator.pushReplacement(context, FadeRoute(page: const DashboardScreen())); } else { setState(() { _errorMessage = error; }); } } }

  @override Widget build(BuildContext context) { return LayoutBuilder(builder: (context, constraints) => (constraints.maxWidth < 700) ? _buildSmallScreenLayout() : _buildSplitScreenLayout()); }

  Widget _buildSplitScreenLayout() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          Expanded(flex: 2, child: Padding(padding: const EdgeInsets.all(24.0), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: const AnimatedGradientBox()))),
          Expanded(
            flex: 3,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StaggeredItem(index: 0, child: Container(height: 80, alignment: Alignment.centerLeft, child: getUniversalImage('assets/croplogo.jpg', fit: BoxFit.contain))),
                      const SizedBox(height: 24),
                      const StaggeredItem(index: 1, child: Text("Access Portal", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1A1F36)))),
                      const SizedBox(height: 8),
                      StaggeredItem(index: 2, child: Text("Enter your unique access code to begin.", style: TextStyle(color: Colors.grey.shade600, fontSize: 16))),
                      const SizedBox(height: 40),
                      StaggeredItem(index: 3, child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (_errorMessage != null) ...[Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.shade200)), child: Row(children: [Icon(Icons.error_outline, color: Colors.red), SizedBox(width: 8), Expanded(child: Text(_errorMessage!, style: TextStyle(color: Colors.red.shade800)))])), SizedBox(height: 20)], TextFormField(controller: _codeController, style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2), decoration: InputDecoration(labelText: "Unique Access Code", hintText: "e.g. VP101", prefixIcon: const Icon(Icons.qr_code, color: Colors.indigo)), validator: (value) => (value == null || value.isEmpty) ? 'Please enter code' : null), const SizedBox(height: 30), Container(height: 60, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: const LinearGradient(colors: [Color(0xFF3F51B5), Color(0xFF00BCD4)], begin: Alignment.topLeft, end: Alignment.bottomRight), boxShadow: [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))]), child: ElevatedButton(onPressed: _isLoading ? null : _attemptLogin, style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: _isLoading ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Unlock Dashboard", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5))))]))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallScreenLayout() { return Scaffold(backgroundColor: const Color(0xFFF8F9FE), body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [getUniversalImage('assets/logo.png', fit: BoxFit.contain), const SizedBox(height: 20), const Text("Visual Pro", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 40), Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)), child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (_errorMessage != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_errorMessage!, style: const TextStyle(color: Colors.red))), TextFormField(controller: _codeController, decoration: const InputDecoration(labelText: "Access Code", prefixIcon: Icon(Icons.qr_code)), validator: (value) => (value == null || value.isEmpty) ? 'Enter code' : null), const SizedBox(height: 20), ElevatedButton(onPressed: _isLoading ? null : _attemptLogin, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3F51B5), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)), child: _isLoading ? const Text("Verifying...") : const Text("Unlock Dashboard"))])))])))); }
}

// --- C. CRM DASHBOARD SCREEN ---

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showNotifications(BuildContext context) {
    Navigator.of(context).push(
        PageRouteBuilder(
            opaque: false,
            barrierDismissible: true,
            barrierColor: Colors.black.withOpacity(0.1), // Subtle dim
            pageBuilder: (context, animation, secondaryAnimation) {
              return Stack(
                children: [
                  // Full screen blur
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Container(color: Colors.transparent),
                  ),
                  // Dismissible area
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(color: Colors.transparent),
                  ),
                  // Notification Menu
                  Positioned(
                    top: 70, // Below header
                    right: 80, // Aligned near bell
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, -0.1), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
                      child: FadeTransition(
                        opacity: animation,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              width: 320,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.8),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.6)),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text("Notifications", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                                  const SizedBox(height: 16),
                                  // Empty State
                                  Center(
                                    child: Column(
                                      children: [
                                        Icon(Icons.notifications_off_outlined, size: 40, color: Colors.grey.withOpacity(0.5)),
                                        const SizedBox(height: 8),
                                        // Added fontSize: 25 here
                                        Text("No new notifications", style: TextStyle(color: Colors.grey.shade600, fontSize: 25)),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();

    return Scaffold(
      body: Stack(
        children: [
          // 1. GLOBAL MESH GRADIENT BACKGROUND
          const Positioned.fill(child: MeshGradientBackground()),

          // 2. CONTENT ON TOP
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- GLASS SIDEBAR ---
              ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    width: 250,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      border: Border(right: BorderSide(color: Colors.grey.withOpacity(0.1), width: 0.5)),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        // Minimal Logo
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              // UPDATED LOGO SIZE
                                height: 50,
                                width: 180,
                                child: getUniversalImage('assets/logotransp.png', fit: BoxFit.contain)
                            ),
                          ],
                        ),
                        const SizedBox(height: 40),

                        Flexible(
                          child: ListView(
                            padding: EdgeInsets.zero,
                            children: [
                              _buildSidebarItem(context, state, "Dashboard", Icons.dashboard_rounded, 'dashboard'),
                              _buildSidebarItem(context, state, "Doctors", Icons.people_alt_rounded, 'doctors'),
                              _buildSidebarItem(context, state, "Schedule", Icons.calendar_today_rounded, 'schedule'),
                              _buildSidebarItem(context, state, "Inventory", Icons.inventory_2_rounded, 'inventory'),
                              _buildSidebarItem(context, state, "Analytics", Icons.analytics_rounded, 'analytics'),
                            ],
                          ),
                        ),

                        const Divider(),
                        _buildSidebarItem(context, state, "Company Info", Icons.business, 'company'),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),

              // --- MAIN CONTENT AREA ---
              Expanded(
                child: Column(
                  children: [
                    // GLASS HEADER
                    ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                        child: Container(
                          height: 80,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1), width: 0.5)),
                          ),
                          child: Row(
                            children: [
                              Text(_getTitle(state.currentView), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                              const SizedBox(width: 24),
                              // Expanded Search Bar with NO extra padding
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 0),
                                  child: AnimatedSearchField(onChanged: (val) => state.setSearchQuery(val)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                onPressed: () => _showNotifications(context),
                                icon: const Icon(Icons.notifications_none, color: Colors.black54),
                              ),
                              const SizedBox(width: 24),
                              // GLASS USER BADGE WITH MENU
                              PopupMenuButton<String>(
                                offset: const Offset(0, 50),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                onSelected: (value) async {
                                  if (value == 'logout') {
                                    await AuthService().logout();
                                    if (context.mounted) Navigator.pushAndRemoveUntil(context, FadeRoute(page: const LoginScreen()), (r) => false);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'profile', child: Row(children: [Icon(Icons.person, size: 20), SizedBox(width: 10), Text("Profile")])),
                                  const PopupMenuItem(value: 'settings', child: Row(children: [Icon(Icons.settings, size: 20), SizedBox(width: 10), Text("Settings")])),
                                  const PopupMenuDivider(),
                                  const PopupMenuItem(value: 'logout', child: Row(children: [Icon(Icons.logout, color: Colors.red, size: 20), SizedBox(width: 10), Text("Log Out", style: TextStyle(color: Colors.red))])),
                                ],
                                child: GlassUserBadge(
                                  name: "Rahul Verma",
                                  imagePath: state.companyLogoPath,
                                  // Removed onTap callback to let PopupMenuButton handle it
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Dynamic Body Content
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
                          return Stack(
                            alignment: Alignment.topLeft,
                            children: <Widget>[
                              ...previousChildren,
                              if (currentChild != null) currentChild,
                            ],
                          );
                        },
                        child: _buildBody(context, state),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getTitle(String view) {
    switch(view) {
      case 'dashboard': return 'Overview';
      case 'doctors': return 'Doctors & Visual Aids';
      case 'inventory': return 'Sample Inventory';
      case 'analytics': return 'Reports';
      default: return 'Visual Pro';
    }
  }

  Widget _buildSidebarItem(BuildContext context, AppState state, String title, IconData icon, String viewId) {
    final bool isActive = state.currentView == viewId;
    return InkWell(
      onTap: () => state.setView(viewId),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withOpacity(0.4) : Colors.transparent, // Glassy active state
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isActive ? const Color(0xFF1E88E5) : Colors.black54),
            const SizedBox(width: 12),
            Text(title, style: TextStyle(color: isActive ? const Color(0xFF1E88E5) : Colors.black87, fontWeight: isActive ? FontWeight.w600 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppState state) {
    switch (state.currentView) {
      case 'dashboard':
        return _buildCRMDashboard(context, state);
      case 'doctors':
        return _buildDoctorsList(context, state);
      case 'inventory':
        return _buildPlaceholder("Inventory System Coming Soon");
      case 'analytics':
        return const ReportsScreen(); // Using existing report screen
      default:
        return _buildCRMDashboard(context, state);
    }
  }

  // --- THE NEW CRM DASHBOARD (MediVisio Style) ---
  Widget _buildCRMDashboard(BuildContext context, AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Stats Row
          Row(
            children: [
              CRMStatCard(title: "Covered Doctors", value: "150", subtitle: "Target Territory", icon: Icons.person_pin_circle_outlined, color: const Color(0xFF2196F3)), // Blue
              const SizedBox(width: 20),
              CRMStatCard(title: "Today's Schedule", value: "8 Visits", subtitle: "Next: Dr. Sharma at 11:00 AM", icon: Icons.calendar_today, color: const Color(0xFF4CAF50)), // Green
              const SizedBox(width: 20),
              CRMStatCard(title: "Pending Tasks", value: "5 Items", subtitle: "2 Sample Requests", icon: Icons.assignment_outlined, color: const Color(0xFFFF9800)), // Orange
            ],
          ),
          const SizedBox(height: 30),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 2. Recent Visit History (Timeline)
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Recent Visit History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 20),
                      _buildTimelineItem("10:30", "Dr. A. Gupta", "Presented new cardio data & left samples.", Colors.blue),
                      _buildTimelineItem("09:45", "City Clinic", "Met Head Nurse re: supply stock.", Colors.green),
                      _buildTimelineItem("Yesterday", "Dr. K. Lee", "Scheduled lunch presentation for next week.", Colors.orange),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              // 3. Quick Actions
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Quick Actions", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 20),
                      _buildActionBtn(Icons.add, "Log Visit"),
                      const SizedBox(height: 10),
                      _buildActionBtn(Icons.calendar_month, "Schedule Visit"),
                      const SizedBox(height: 10),
                      _buildActionBtn(Icons.play_arrow_rounded, "Start Presentation", onTap: () => state.setView('doctors')),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),
          // 4. Footer Row (POPULATED CONTENT)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Upcoming Presentations", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 16),
                    _buildUpcomingCard("Dr. Desai - Cardio Deck", "Today at 4:30 PM", Colors.orange.shade50, Colors.orange),
                    const SizedBox(height: 12),
                    _buildUpcomingCard("Dr. K. Nair - Ortho Samples", "Tomorrow at 11:00 AM", Colors.blue.shade50, Colors.blue),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Recently Modified Decks", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildDeckCard("Cardio", "12 Slides", Colors.redAccent)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildDeckCard("Ortho", "8 Slides", Colors.blueAccent)),
                      ],
                    )
                  ],
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- NEW WIDGETS FOR FOOTER ---
  Widget _buildUpcomingCard(String title, String time, Color bg, Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.2))),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.event_note, color: accent, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(time, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
            child: const Text("Scheduled", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildDeckCard(String title, String subtitle, Color color) {
    return Container(
      height: 100,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.8), color], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Icons.slideshow, color: Colors.white.withOpacity(0.9), size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildTimelineItem(String time, String title, String desc, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 60, child: Text(time, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.bold))),
          Column(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              Container(width: 2, height: 40, color: Colors.grey.shade300),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.black87),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // --- REBUILT DOCTORS LIST (Matching MediVisio Layout) ---
  Widget _buildDoctorsList(BuildContext context, AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. DOCTOR SUMMARY CARDS
          Row(
            children: [
              DoctorSummaryCard(title: "Total Doctors", value: "${state.totalDoctors}", subtitle: "Target Territory", icon: Icons.people, gradientColors: const [Color(0xFF2196F3), Color(0xFF64B5F6)]),
              const SizedBox(width: 20),
              const DoctorSummaryCard(title: "Active This Month", value: "85", subtitle: "Visited", icon: Icons.calendar_month, gradientColors: [Color(0xFF66BB6A), Color(0xFFA5D6A7)]),
              const SizedBox(width: 20),
              const DoctorSummaryCard(title: "New Added", value: "5", subtitle: "This Week", icon: Icons.person_add, gradientColors: [Color(0xFFFFCA28), Color(0xFFFFE082)]),
            ],
          ),

          const SizedBox(height: 32),

          // 2. CATEGORY SELECTOR + ADD BUTTON
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.categories.length + 1,
                    itemBuilder: (c, i) {
                      if (i == state.categories.length) {
                        return IconButton(onPressed: () => _showInputDialog(context, "New Category", (v) => state.addCategory(v)), icon: const Icon(Icons.add_circle, color: Colors.blue));
                      }
                      final cat = state.categories[i];
                      final isSel = state.selectedCategoryId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ChoiceChip(
                          label: Text(cat.name),
                          selected: isSel,
                          onSelected: (v) => state.selectCategory(cat.id),
                          selectedColor: const Color(0xFFE3F2FD),
                          backgroundColor: Colors.white.withOpacity(0.8),
                          labelStyle: TextStyle(color: isSel ? const Color(0xFF1565C0) : Colors.black87, fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSel ? Colors.blue.withOpacity(0.2) : Colors.grey.shade200)),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Quick Add Doctor Button
              Container(
                height: 45,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF7043), Color(0xFFFFAB91)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
                ),
                child: ElevatedButton.icon(
                  onPressed: () => _showInputDialog(context, "New Doctor Name", (val) => state.addDoctor(state.selectedCategoryId!, val)),
                  icon: const Icon(Icons.add, color: Colors.white, size: 18),
                  label: const Text("Add New Doctor", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                ),
              )
            ],
          ),

          const SizedBox(height: 24),

          // 3. DOCTORS TABLE LIST
          Container(
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]
            ),
            child: Builder(
                builder: (context) {
                  List<Doctor> displayedDoctors = [];
                  Map<String, Category> doctorCategoryMap = {};

                  // Logic to filter doctors... (Same as before)
                  if (state.searchQuery.trim().isEmpty) {
                    if (state.selectedCategoryId != null) {
                      try {
                        final cat = state.categories.firstWhere((c) => c.id == state.selectedCategoryId);
                        displayedDoctors = List.from(cat.doctors);
                        for (var d in displayedDoctors) doctorCategoryMap[d.id] = cat;
                      } catch (e) {}
                    }
                  } else {
                    for (var cat in state.categories) {
                      for (var doc in cat.doctors) {
                        if (doc.name.toLowerCase().contains(state.searchQuery.toLowerCase())) {
                          displayedDoctors.add(doc);
                          doctorCategoryMap[doc.id] = cat;
                        }
                      }
                    }
                  }

                  if (displayedDoctors.isEmpty) return const Padding(padding: EdgeInsets.all(40), child: Center(child: Text("No doctors found")));

                  return Column(
                    children: [
                      // Table Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        child: Row(
                          children: const [
                            Expanded(flex: 3, child: Text("Doctor Name", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
                            Expanded(flex: 2, child: Text("Specialty", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
                            Expanded(flex: 2, child: Text("Hospital/Clinic", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
                            Expanded(flex: 2, child: Text("Last Visit", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
                            SizedBox(width: 40, child: Text("Action", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // Table Rows
                      ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayedDoctors.length,
                          itemBuilder: (context, index) {
                            final doc = displayedDoctors[index];
                            final parentCat = doctorCategoryMap[doc.id]!;
                            // Dummy Data generation for UI
                            final hospitals = ["City Heart Centre", "Hope Clinic", "General Hospital", "Patel Clinic"];
                            final visits = ["2 days ago", "1 week ago", "Yesterday", "Today"];
                            final hospital = hospitals[index % hospitals.length];
                            final visit = visits[index % visits.length];

                            return HoverCard(
                              onTap: () => Navigator.push(context, FadeRoute(page: VisualAidListScreen(category: parentCat, doctor: doc))),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                decoration: BoxDecoration(
                                    border: Border(bottom: BorderSide(color: Colors.grey.shade50)),
                                    // Subtle row gradient for "MediVisio" look
                                    gradient: LinearGradient(
                                        colors: [Colors.white.withOpacity(0.5), Colors.blue.withOpacity(0.01)],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight
                                    )
                                ),
                                child: Row(
                                  children: [
                                    // Name + Avatar
                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        children: [
                                          CircleAvatar(radius: 18, backgroundColor: Colors.blue.shade50, child: Text(doc.name.substring(0,1), style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14))),
                                          const SizedBox(width: 12),
                                          Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1F36))),
                                        ],
                                      ),
                                    ),
                                    // Specialty
                                    Expanded(flex: 2, child: Text(parentCat.name, style: const TextStyle(fontSize: 13, color: Colors.black87))),
                                    // Hospital
                                    Expanded(flex: 2, child: Text(hospital, style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
                                    // Last Visit
                                    Expanded(flex: 2, child: Text(visit, style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
                                    // Action
                                    SizedBox(
                                      width: 40,
                                      child: PopupMenuButton<String>(
                                          icon: Icon(Icons.more_horiz, color: Colors.grey.shade400, size: 20),
                                          onSelected: (v) { if (v == 'delete') state.removeDoctor(parentCat.id, doc.id); },
                                          itemBuilder: (c) => [const PopupMenuItem(value: 'delete', child: Text("Delete", style: TextStyle(color: Colors.red)))]
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            );
                          }
                      ),
                    ],
                  );
                }
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String text) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.construction, size: 64, color: Colors.grey.shade300), const SizedBox(height: 16), Text(text, style: TextStyle(fontSize: 20, color: Colors.grey.shade400))]));
}

// --- SUB-SCREENS ---

class VisualAidListScreen extends StatefulWidget {
  final Category category; final Doctor doctor;
  const VisualAidListScreen({required this.category, required this.doctor, super.key});
  @override State<VisualAidListScreen> createState() => _VisualAidListScreenState();
}

class _VisualAidListScreenState extends State<VisualAidListScreen> {
  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    Category currentCat; Doctor currentDoc;
    try { currentCat = state.categories.firstWhere((c) => c.id == widget.category.id); currentDoc = currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id); } catch (e) { return const SizedBox(); }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      // DECORATED APP BAR
      appBar: AppBar(
        toolbarHeight: 80,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 80,
        leading: Center(
          child: Container(
            margin: const EdgeInsets.only(left: 24),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
            child: IconButton(icon: const Icon(Icons.arrow_back_rounded, color: Colors.black87), onPressed: () => Navigator.pop(context)),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: "name_${currentDoc.id}",
              child: Material(
                color: Colors.transparent,
                child: Text(currentDoc.name, style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1A1F36))),
              ),
            ),
            Text("${currentDoc.visualAids.length} Collections", style: TextStyle(fontSize: 14, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      // MODERN GRID VIEW
      body: currentDoc.visualAids.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // PULSE ANIMATION FOR EMPTY STATE
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))]),
              child: PulseIcon(icon: Icons.folder_off_rounded, size: 60, color: Colors.indigo.shade100),
            ),
            const SizedBox(height: 20),
            Text("No presentations yet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
            Text("Create a new folder to get started", style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
          ],
        ),
      )
          : GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220, // Responsive cards
            childAspectRatio: 0.85,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: currentDoc.visualAids.length,
          itemBuilder: (context, index) {
            final aid = currentDoc.visualAids[index];
            return StaggeredItem(
              index: index,
              child: HoverCard(
                onTap: () => Navigator.push(context, FadeRoute(page: VisualAidDetailScreen(category: widget.category, doctor: widget.doctor, visualAid: aid))),
                child: Stack(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Center(
                            child: Hero(
                              tag: "aid_${aid.id}",
                              child: Container(
                                width: 80, height: 80,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F4FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.folder_special_rounded, size: 36, color: Color(0xFF4E5AE8)),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                Text(aid.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A1F36))),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(6)),
                                  child: Text("${aid.slidePaths.length} Slides", style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: PopupMenuButton<String>(
                        icon: Icon(Icons.more_horiz_rounded, color: Colors.grey.shade400),
                        onSelected: (val) {
                          if(val == 'delete') state.removeVisualAid(widget.category.id, widget.doctor.id, aid.id);
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, color: Colors.red, size: 18), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))])),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            );
          }
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4E5AE8),
        elevation: 4,
        icon: const Icon(Icons.create_new_folder_rounded, color: Colors.white),
        label: const Text("New Folder", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _showInputDialog(context, "Visual Aid Name", (val) => state.addVisualAid(widget.category.id, widget.doctor.id, val)),
      ),
    );
  }
}

class VisualAidDetailScreen extends StatefulWidget {
  final Category category; final Doctor doctor; final VisualAid visualAid;
  const VisualAidDetailScreen({required this.category, required this.doctor, required this.visualAid, super.key});
  @override State<VisualAidDetailScreen> createState() => _VisualAidDetailScreenState();
}

class _VisualAidDetailScreenState extends State<VisualAidDetailScreen> {
  // REMOVED: _analyzeSlidesWithAI method

  void _startPresentation(BuildContext context, VisualAid aid) async {
    if(aid.slidePaths.isNotEmpty) {
      showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Center(child: CircularProgressIndicator(color: Colors.white)));
      double? lat, lng;
      try {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
          Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          lat = position.latitude; lng = position.longitude;
        }
      } catch (e) { debugPrint("Loc error: $e"); }
      if (context.mounted) { Navigator.pop(context); Navigator.push(context, FadeRoute(page: SlideshowPlayer(visualAid: aid, doctorName: widget.doctor.name, latitude: lat, longitude: lng))); }
    } else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Add some slides first!"))); }
  }
  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    Category currentCat; Doctor currentDoc; VisualAid currentAid;
    try { currentCat = state.categories.firstWhere((c) => c.id == widget.category.id); currentDoc = currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id); currentAid = currentDoc.visualAids.firstWhere((v) => v.id == widget.visualAid.id); } catch (e) { return const SizedBox(); }

    return Scaffold(
      appBar: AppBar(
          title: Text(currentAid.name),
          actions: [
            // REMOVED: AI Analyze Button
            IconButton(icon: const Icon(Icons.slideshow_rounded, size: 32, color: Colors.indigo), onPressed: () => _startPresentation(context, currentAid), tooltip: "Start Presentation"),
            const SizedBox(width: 12)
          ]
      ),
      floatingActionButton: FloatingActionButton.extended(icon: const Icon(Icons.add_photo_alternate_rounded), label: const Text("Upload Slides"), onPressed: () { state.addSlide(widget.category.id, widget.doctor.id, widget.visualAid.id); }),
      body: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Manage Slides (${currentAid.slidePaths.length})", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)), Text("Tap Name to Rename", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 12))])),
        Expanded(child: GridView.builder(padding: const EdgeInsets.all(12), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, crossAxisSpacing: 8, mainAxisSpacing: 16, childAspectRatio: 1.1), itemCount: currentAid.slidePaths.length, itemBuilder: (context, index) {
          // UPDATED GRID ITEM
          return StaggeredItem(
            index: index,
            child: LongPressDraggable<int>(
                data: index,
                feedback: Opacity(opacity: 0.7, child: Material(elevation: 4, borderRadius: BorderRadius.circular(8), child: Container(width: 100, height: 66, decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), image: DecorationImage(image: getUniversalImageProvider(currentAid.slidePaths[index]), fit: BoxFit.cover))))),
                childWhenDragging: Container(decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8))),
                child: DragTarget<int>(
                    onWillAccept: (data) => data != index,
                    onAccept: (draggedIndex) => state.swapSlides(widget.category.id, widget.doctor.id, widget.visualAid.id, draggedIndex, index),
                    builder: (context, candidateData, rejectedData) {
                      return Column(
                        children: [
                          Expanded(
                            child: Stack(children: [
                              Container(decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8), border: candidateData.isNotEmpty ? Border.all(color: Colors.indigo, width: 3) : null, image: DecorationImage(image: getUniversalImageProvider(currentAid.slidePaths[index]), fit: BoxFit.cover), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 2, offset: const Offset(0, 1))])),
                              Positioned(top: 2, right: 2, child: GestureDetector(onTap: () => state.removeSlide(widget.category.id, widget.doctor.id, widget.visualAid.id, index), child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.close_rounded, size: 14, color: Colors.red))))
                            ]),
                          ),
                          const SizedBox(height: 4),
                          // RENAME FEATURE
                          InkWell(
                            onTap: () => _showInputDialog(context, "Rename Slide", (val) => state.renameSlide(widget.category.id, widget.doctor.id, widget.visualAid.id, index, val), initialValue: currentAid.slideNames[index]),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                              child: Text(
                                  currentAid.slideNames[index],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)
                              ),
                            ),
                          )
                        ],
                      );
                    }
                )
            ),
          );
        }))
      ]),
    );
  }
}

class SlideshowPlayer extends StatefulWidget {
  final VisualAid visualAid; final String doctorName; final double? latitude; final double? longitude;
  const SlideshowPlayer({required this.visualAid, required this.doctorName, this.latitude, this.longitude, super.key});
  @override State<SlideshowPlayer> createState() => _SlideshowPlayerState();
}
class _SlideshowPlayerState extends State<SlideshowPlayer> {
  final CarouselSliderController _controller = CarouselSliderController();
  int _current = 0; late DateTime _startTime;
  @override void initState() { super.initState(); _startTime = DateTime.now(); }
  void _finishPresentation() {
    final int duration = DateTime.now().difference(_startTime).inSeconds;
    Provider.of<AppState>(context, listen: false).addReport(widget.doctorName, widget.visualAid.name, duration, lat: widget.latitude, lng: widget.longitude);
    Navigator.pop(context);

    // CUSTOM SUCCESS ANIMATION DIALOG
    showDialog(
        context: context,
        builder: (c) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.elasticOut,
              builder: (context, val, child) {
                return Transform.scale(
                  scale: val,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(color: Color(0xFFE8F5E9), shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded, color: Color(0xFF2E7D32), size: 40),
                        ),
                        const SizedBox(height: 16),
                        const Text("Report Saved!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                        const SizedBox(height: 8),
                        const Text("Great job on your presentation.", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                );
              }
          ),
        )
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(child: CarouselSlider(carouselController: _controller, options: CarouselOptions(height: MediaQuery.of(context).size.height, viewportFraction: 1.0, enableInfiniteScroll: false, scrollPhysics: const BouncingScrollPhysics(), onPageChanged: (index, reason) { setState(() { _current = index; }); }), items: widget.visualAid.slidePaths.map((path) { return Container(width: MediaQuery.of(context).size.width, child: InteractiveViewer(minScale: 1.0, maxScale: 4.0, child: getUniversalImage(path, fit: BoxFit.contain))); }).toList())),
        Positioned(top: 40, right: 20, child: IconButton(icon: const Icon(Icons.close, color: Colors.white, size: 30), onPressed: _finishPresentation)),

        // UPDATED BOTTOM BAR (MINIMAL STYLE)
        Positioned(
            bottom: 30, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Smaller padding
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6), // Slightly more transparent
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]
                ),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          iconSize: 24, // Smaller icons
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.arrow_circle_left_rounded, color: _current > 0 ? Colors.white : Colors.white24),
                          onPressed: () => _controller.previousPage()
                      ),
                      const SizedBox(width: 12), // Tighter spacing
                      // DISPLAYS SLIDE NAME INSTEAD OF NUMBER
                      Text(
                          widget.visualAid.slideNames[_current],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13) // Smaller text
                      ),
                      const SizedBox(width: 12), // Tighter spacing
                      IconButton(
                          iconSize: 24, // Smaller icons
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.arrow_circle_right_rounded, color: _current < widget.visualAid.slidePaths.length - 1 ? Colors.white : Colors.white24),
                          onPressed: () => _controller.nextPage()
                      )
                    ]
                ),
              ),
            )
        )
      ]),
    );
  }
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    List<int> chartData = List.filled(7, 0);
    for(var r in state.reports) {
      int dayDiff = DateTime.now().difference(r.date).inDays;
      if(dayDiff < 7) chartData[6 - dayDiff]++;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      // App bar removed as it's now embedded in the dashboard shell
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- 1. DECORATED CHART SECTION ---
            StaggeredItem(
              index: 0,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: const Color(0xFF1A1F36).withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Weekly Engagement", style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                            const SizedBox(height: 4),
                            Text("${state.reports.length} Visits", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFF1A1F36))),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(20)),
                          child: const Row(
                            children: [
                              Icon(Icons.trending_up, size: 16, color: Color(0xFF2E7D32)),
                              SizedBox(width: 4),
                              Text("+12%", style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 24),
                    // FIXED: Increased height from 180 to 320 to prevent 59px overflow
                    SizedBox(height: 320, child: SimpleBarChart(values: chartData)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),
            const StaggeredItem(index: 1, child: Text("Recent History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)))),
            const SizedBox(height: 16),

            // --- 2. DECORATED LIST SECTION ---
            state.reports.isEmpty
                ? StaggeredItem(
              index: 2,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    // NEW: PULSE ICON
                    PulseIcon(icon: Icons.history_toggle_off, size: 48, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text("No recent activity", style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            )
                : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.reports.length,
                separatorBuilder: (c, i) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final report = state.reports[index];
                  // Format duration nicely
                  final mins = report.durationSeconds ~/ 60;
                  final secs = report.durationSeconds % 60;
                  final durationText = mins > 0 ? "${mins}m ${secs}s" : "${secs}s";

                  return StaggeredItem(
                    index: index + 2,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade100),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: [
                          // Doctor Icon
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.person_rounded, color: Color(0xFF4E5AE8), size: 20),
                          ),
                          const SizedBox(width: 16),

                          // Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(report.doctorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A1F36))),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.folder_open, size: 12, color: Colors.grey.shade500),
                                    const SizedBox(width: 4),
                                    Text(report.visualAidName, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Stats & Action
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(6)),
                                child: Text(durationText, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                              ),
                              const SizedBox(height: 8),
                              if (report.latitude != null)
                                InkWell(
                                  onTap: () {
                                    launchUrl(Uri.parse("https://www.google.com/maps/search/?api=1&query=${report.latitude},${report.longitude}"), mode: LaunchMode.externalApplication);
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.location_on, size: 12, color: Color(0xFF4E5AE8)),
                                      const SizedBox(width: 2),
                                      const Text("Map", style: TextStyle(fontSize: 11, color: Color(0xFF4E5AE8), fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                )
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                }
            ),
          ],
        ),
      ),
    );
  }
}

void _showInputDialog(BuildContext context, String title, Function(String) onConfirm, {String? initialValue}) {
  TextEditingController controller = TextEditingController(text: initialValue);
  showDialog(context: context, builder: (context) => AlertDialog(title: Text(title), content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(hintText: "Enter value")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(onPressed: () { if (controller.text.isNotEmpty) { onConfirm(controller.text); Navigator.pop(context); }}, child: const Text("Save"))]));
}