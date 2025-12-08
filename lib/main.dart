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

// ==================== 1. UI HELPERS & PAINTERS ====================

ImageProvider getUniversalImageProvider(String path) {
  if (kIsWeb) return NetworkImage(path);
  return FileImage(File(path));
}

Widget getUniversalImage(String path, {BoxFit fit = BoxFit.cover}) {
  if (path.startsWith('assets/')) {
    return Image.asset(path, fit: fit, errorBuilder: (c, e, s) => Container(color: Colors.grey.shade200, child: Icon(Icons.image, color: Colors.grey)));
  }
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

// --- NEW: DONUT CHART PAINTER ---
class DonutChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  DonutChartPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width / 2, size.height / 2);
    final strokeWidth = radius * 0.4;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    double startAngle = -pi / 2;
    double total = values.fold(0, (sum, item) => sum + item);

    if (total == 0) return;

    for (int i = 0; i < values.length; i++) {
      final sweepAngle = (values[i] / total) * 2 * pi;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      if (sweepAngle > 0.1) {
        canvas.drawArc(rect, startAngle + 0.05, sweepAngle - 0.05, false, paint);
      } else {
        canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      }
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ==================== 2. ANIMATIONS & WIDGETS ====================

// --- BACKGROUND MESH GRADIENT ---
class MeshGradientBackground extends StatelessWidget {
  const MeshGradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FA), // Neutral base
      child: Stack(
        children: [
          Positioned(top: -100, left: -100, child: _buildOrb(const Color(0xFFBBDEFB).withOpacity(0.4))),
          Positioned(bottom: -100, right: -100, child: _buildOrb(const Color(0xFFE1BEE7).withOpacity(0.4))),
          BackdropFilter(filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60), child: Container(color: Colors.transparent)),
        ],
      ),
    );
  }

  Widget _buildOrb(Color color) {
    return Container(
      width: 600, height: 600,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [BoxShadow(blurRadius: 120, color: color)]),
    );
  }
}

// --- PULSE ICON ---
class PulseIcon extends StatefulWidget {
  final IconData icon; final Color color; final double size;
  const PulseIcon({super.key, required this.icon, required this.color, required this.size});
  @override State<PulseIcon> createState() => _PulseIconState();
}
class _PulseIconState extends State<PulseIcon> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override void initState() { super.initState(); _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true); }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    return ScaleTransition(scale: Tween(begin: 1.0, end: 1.15).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)), child: Icon(widget.icon, color: widget.color, size: widget.size));
  }
}

// --- GLASS USER BADGE ---
class GlassUserBadge extends StatelessWidget {
  final String name; final String? imagePath;
  const GlassUserBadge({super.key, required this.name, this.imagePath});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.25),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.4)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16, backgroundColor: Colors.white.withOpacity(0.8),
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

// --- ANIMATED SEARCH FIELD ---
class AnimatedSearchField extends StatefulWidget {
  final Function(String) onChanged;
  const AnimatedSearchField({super.key, required this.onChanged});
  @override State<AnimatedSearchField> createState() => _AnimatedSearchFieldState();
}
class _AnimatedSearchFieldState extends State<AnimatedSearchField> {
  final FocusNode _focus = FocusNode(); bool _hasFocus = false;
  @override void initState() { super.initState(); _focus.addListener(() => setState(() => _hasFocus = _focus.hasFocus)); }
  @override void dispose() { _focus.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 16), height: 45,
          transform: Matrix4.identity()..scale(_hasFocus ? 1.01 : 1.0),
          decoration: BoxDecoration(color: _hasFocus ? Colors.white : Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12), boxShadow: _hasFocus ? [BoxShadow(color: const Color(0xFF4E5AE8).withOpacity(0.4), blurRadius: 12, spreadRadius: 1)] : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))], border: Border.all(color: _hasFocus ? Colors.white.withOpacity(0.5) : Colors.white.withOpacity(0.3), width: 1.5)),
          child: Row(children: [Icon(Icons.search_rounded, color: _hasFocus ? const Color(0xFF4E5AE8) : Colors.grey.shade600), const SizedBox(width: 12), Expanded(child: TextField(focusNode: _focus, onChanged: widget.onChanged, decoration: InputDecoration(hintText: "Search for Doctor...", border: InputBorder.none, hintStyle: TextStyle(color: Colors.grey.shade600))))]),
        ),
      ),
    );
  }
}

// --- STAGGERED ANIMATION ---
class StaggeredItem extends StatefulWidget {
  final int index; final Widget child;
  const StaggeredItem({super.key, required this.index, required this.child});
  @override State<StaggeredItem> createState() => _StaggeredItemState();
}
class _StaggeredItemState extends State<StaggeredItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller; late Animation<Offset> _offset; late Animation<double> _fade;
  @override void initState() { super.initState();
  _controller = AnimationController(duration: const Duration(milliseconds: 800), vsync: this);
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
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _isHovered ? const Color(0xFF4E5AE8).withOpacity(0.15) : Colors.black.withOpacity(0.05), blurRadius: _isHovered ? 25 : 15, offset: const Offset(0, 8), spreadRadius: -2)]
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// --- CRM STAT CARD ---
class CRMStatCard extends StatelessWidget {
  final String title; final String value; final String subtitle; final IconData icon; final Color color;
  const CRMStatCard({super.key, required this.title, required this.value, required this.subtitle, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 2,
      child: Container(
        height: 135,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -2)]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(title, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13, fontWeight: FontWeight.w600))), Icon(icon, color: Colors.white.withOpacity(0.8), size: 20)]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold))),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11))
            ])
          ],
        ),
      ),
    );
  }
}

// --- DOCTOR SUMMARY CARD ---
class DoctorSummaryCard extends StatelessWidget {
  final String title; final String value; final String subtitle; final IconData icon; final List<Color> gradientColors;
  const DoctorSummaryCard({super.key, required this.title, required this.value, required this.subtitle, required this.icon, required this.gradientColors});
  @override Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 120, padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: gradientColors.last.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -2)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)), Icon(icon, color: Colors.white.withOpacity(0.8), size: 20)]), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)), Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11))])]),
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

// UPDATED DOCTOR MODEL
class Doctor {
  final String id;
  final String name;
  final String hospital;
  final String phone;
  final String email;
  final String address;
  final String dob;       // New: Date of Birth
  final String? imagePath;// New: Profile Picture Path
  final List<VisualAid> visualAids;

  Doctor({
    required this.id,
    required this.name,
    this.hospital = "General Clinic",
    this.phone = "",
    this.email = "",
    this.address = "",
    this.dob = "",        // Default empty
    this.imagePath,       // Default null
    this.visualAids = const []
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'hospital': hospital,
    'phone': phone,
    'email': email,
    'address': address,
    'dob': dob,           // Save DOB
    'imagePath': imagePath,// Save Image
    'visualAids': visualAids.map((v) => v.toJson()).toList()
  };

  factory Doctor.fromJson(Map<String, dynamic> json) => Doctor(
    id: json['id'],
    name: json['name'],
    hospital: json['hospital'] ?? "General Clinic",
    phone: json['phone'] ?? "",
    email: json['email'] ?? "",
    address: json['address'] ?? "",
    dob: json['dob'] ?? "", // Load DOB
    imagePath: json['imagePath'], // Load Image
    visualAids: (json['visualAids'] as List).map((v) => VisualAid.fromJson(v)).toList()
  );
}

class Category { final String id; final String name; final List<Doctor> doctors; Category({required this.id, required this.name, this.doctors = const []}); Map<String, dynamic> toJson() => {'id': id, 'name': name, 'doctors': doctors.map((d) => d.toJson()).toList()}; factory Category.fromJson(Map<String, dynamic> json) => Category(id: json['id'], name: json['name'], doctors: (json['doctors'] as List).map((d) => Doctor.fromJson(d)).toList()); }

class InventoryItem {
  final String id; final String name; int quantity; final String type;
  InventoryItem({required this.id, required this.name, required this.quantity, required this.type});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'quantity': quantity, 'type': type};
  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(id: json['id'], name: json['name'], quantity: json['quantity'], type: json['type']);
}

class Appointment {
  final String id; final String doctorId; final String doctorName; final DateTime date; final String notes;
  Appointment({required this.id, required this.doctorId, required this.doctorName, required this.date, required this.notes});
  Map<String, dynamic> toJson() => {'id': id, 'doctorId': doctorId, 'doctorName': doctorName, 'date': date.toIso8601String(), 'notes': notes};
  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(id: json['id'], doctorId: json['doctorId'], doctorName: json['doctorName'], date: DateTime.parse(json['date']), notes: json['notes']);
}

class ExpenseItem {
  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String notes;

  ExpenseItem({required this.id, required this.category, required this.amount, required this.date, required this.notes});

  Map<String, dynamic> toJson() => {
    'id': id, 'category': category, 'amount': amount, 'date': date.toIso8601String(), 'notes': notes
  };

  factory ExpenseItem.fromJson(Map<String, dynamic> json) => ExpenseItem(
      id: json['id'],
      category: json['category'],
      amount: json['amount'],
      date: DateTime.parse(json['date']),
      notes: json['notes'] ?? ''
  );
}

class AppState extends ChangeNotifier {
  List<Category> _categories = [];
  List<CallReport> _reports = [];
  List<InventoryItem> _inventory = [];
  List<Appointment> _appointments = [];
  List<ExpenseItem> _expenses = [];

  String _companyName = "Visual Pro";
  String _userName = "Rahul Verma";
  String _contactEmail = "contact@visualpro.com";
  String _contactPhone = "+91 98765 43210";
  String _location = "Mumbai, India";
  String? _companyLogoPath;
  final ImagePicker _picker = ImagePicker();
  String _currentView = 'dashboard';
  String? _selectedCategoryId;
  String _searchQuery = "";
  bool _isLoadingData = true;

  List<Category> get categories => _categories;
  List<CallReport> get reports => _reports;
  List<InventoryItem> get inventory => _inventory;
  List<Appointment> get appointments => _appointments;
  List<ExpenseItem> get expenses => _expenses;

  String get companyName => _companyName;
  String get userName => _userName;
  String get contactEmail => _contactEmail;
  String get contactPhone => _contactPhone;
  String get location => _location;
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

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mr_app_data', jsonEncode(_categories.map((c) => c.toJson()).toList()));
    await prefs.setString('mr_app_reports', jsonEncode(_reports.map((r) => r.toJson()).toList()));
    await prefs.setString('mr_app_inventory', jsonEncode(_inventory.map((i) => i.toJson()).toList()));
    await prefs.setString('mr_app_appointments', jsonEncode(_appointments.map((a) => a.toJson()).toList()));
    await prefs.setString('mr_app_expenses', jsonEncode(_expenses.map((e) => e.toJson()).toList()));
    await prefs.setString('mr_company_name', _companyName);
    await prefs.setString('mr_user_name', _userName);
    await prefs.setString('mr_contact_email', _contactEmail);
    await prefs.setString('mr_contact_phone', _contactPhone);
    await prefs.setString('mr_location', _location);
    if(_companyLogoPath != null) await prefs.setString('mr_company_logo', _companyLogoPath!);
  }

  Future<void> _loadData() async {
    await Future.delayed(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();

    final String? encodedData = prefs.getString('mr_app_data');
    if (encodedData != null) { _categories = (jsonDecode(encodedData) as List).map((json) => Category.fromJson(json)).toList(); } else {
      _categories = [
        Category(id: '1', name: 'Orthopedic', doctors: [
          Doctor(id: 'd1', name: 'Dr. Rakesh Sharma', hospital: 'Apollo Hospital', phone: '9876543210', visualAids: [VisualAid(id: 'v1', name: 'Knee Replacement', slidePaths: [], slideNames: [])]),
          Doctor(id: 'd2', name: 'Dr. Anjali Gupta', hospital: 'City Care Clinic', visualAids: [])
        ]),
        Category(id: '2', name: 'Cardiologic', doctors: [
          Doctor(id: 'd3', name: 'Dr. Mahesh Kumar', hospital: 'Heart Center', visualAids: [])
        ]),
      ];
    }
    if (_categories.isNotEmpty) _selectedCategoryId = _categories.first.id;

    final String? encodedReports = prefs.getString('mr_app_reports');
    if (encodedReports != null) { _reports = (jsonDecode(encodedReports) as List).map((json) => CallReport.fromJson(json)).toList(); _reports.sort((a, b) => b.date.compareTo(a.date)); } else {
      _reports = [CallReport(id: 'r1', doctorName: 'Dr. Rakesh Sharma', visualAidName: 'Knee Replacement', date: DateTime.now().subtract(const Duration(days: 1)), durationSeconds: 125, latitude: 19.0760, longitude: 72.8777)];
    }

    final String? encodedInv = prefs.getString('mr_app_inventory');
    if (encodedInv != null) {
      _inventory = (jsonDecode(encodedInv) as List).map((json) => InventoryItem.fromJson(json)).toList();
    } else {
      _inventory = [
        InventoryItem(id: 'i1', name: 'Paracetamol 500mg', quantity: 50, type: 'Sample'),
        InventoryItem(id: 'i2', name: 'Heart Model 3D', quantity: 5, type: 'Gift'),
      ];
    }

    final String? encodedAppt = prefs.getString('mr_app_appointments');
    if (encodedAppt != null) {
      _appointments = (jsonDecode(encodedAppt) as List).map((json) => Appointment.fromJson(json)).toList();
      _appointments.sort((a, b) => a.date.compareTo(b.date));
    }

    final String? encodedExp = prefs.getString('mr_app_expenses');
    if (encodedExp != null) {
      _expenses = (jsonDecode(encodedExp) as List).map((json) => ExpenseItem.fromJson(json)).toList();
      _expenses.sort((a, b) => b.date.compareTo(a.date));
    }

    _companyName = prefs.getString('mr_company_name') ?? "Visual Pro";
    _userName = prefs.getString('mr_user_name') ?? "Rahul Verma";
    _contactEmail = prefs.getString('mr_contact_email') ?? "contact@visualpro.com";
    _contactPhone = prefs.getString('mr_contact_phone') ?? "+91 98765 43210";
    _location = prefs.getString('mr_location') ?? "Mumbai, India";
    _companyLogoPath = prefs.getString('mr_company_logo');
    _isLoadingData = false;
    notifyListeners();
  }

  // --- CRUD OPERATIONS ---
  Future<void> updateCompanyLogo() async { final XFile? image = await _picker.pickImage(source: ImageSource.gallery); if (image != null) { _companyLogoPath = image.path; _saveData(); notifyListeners(); } }

  void updateProfileDetails({String? name, String? company, String? email, String? phone, String? loc}) {
    if(name != null) _userName = name;
    if(company != null) _companyName = company;
    if(email != null) _contactEmail = email;
    if(phone != null) _contactPhone = phone;
    if(loc != null) _location = loc;
    _saveData();
    notifyListeners();
  }

  void addReport(String doctorName, String visualAidName, int durationSeconds, {double? lat, double? lng}) { _reports.insert(0, CallReport(id: DateTime.now().toString(), doctorName: doctorName, visualAidName: visualAidName, date: DateTime.now(), durationSeconds: durationSeconds, latitude: lat, longitude: lng)); _saveData(); notifyListeners(); }
  void clearReports() { _reports.clear(); _saveData(); notifyListeners(); }
  void addCategory(String name) { _categories.add(Category(id: DateTime.now().toString(), name: name, doctors: [])); _saveData(); notifyListeners(); }
  void removeCategory(String id) { _categories.removeWhere((cat) => cat.id == id); if(_selectedCategoryId == id && _categories.isNotEmpty) _selectedCategoryId = _categories.first.id; _saveData(); notifyListeners(); }
  void renameCategory(String id, String newName) { int index = _categories.indexWhere((cat) => cat.id == id); if(index != -1) { _categories[index] = Category(id: _categories[index].id, name: newName, doctors: _categories[index].doctors); _saveData(); notifyListeners(); } }
  void addDoctor(String categoryId, String doctorName) { String finalName = doctorName.trim(); if (!finalName.toLowerCase().startsWith("dr.") && !finalName.toLowerCase().startsWith("dr ")) { finalName = "Dr. $finalName"; } int index = _categories.indexWhere((cat) => cat.id == categoryId); if (index != -1) { _categories[index].doctors.add(Doctor(id: DateTime.now().toString(), name: finalName, visualAids: [])); _saveData(); notifyListeners(); } }
  void removeDoctor(String categoryId, String doctorId) { int index = _categories.indexWhere((cat) => cat.id == categoryId); if (index != -1) { _categories[index].doctors.removeWhere((doc) => doc.id == doctorId); _saveData(); notifyListeners(); } }

  // UPDATED: More generic update method to handle renaming AND info updates
  void updateDoctorInfo(String categoryId, String doctorId, {String? name, String? hospital, String? phone, String? email, String? address, String? dob, String? imagePath}) {
    int catIndex = _categories.indexWhere((cat) => cat.id == categoryId);
    if (catIndex != -1) {
      int docIndex = _categories[catIndex].doctors.indexWhere((d) => d.id == doctorId);
      if(docIndex != -1) {
        Doctor oldDoc = _categories[catIndex].doctors[docIndex];
        String finalName = name ?? oldDoc.name;
        if (name != null) {
           String trimmed = name.trim();
           if (!trimmed.toLowerCase().startsWith("dr.") && !trimmed.toLowerCase().startsWith("dr ")) { finalName = "Dr. $trimmed"; }
           else { finalName = trimmed; }
        }

        _categories[catIndex].doctors[docIndex] = Doctor(
          id: oldDoc.id,
          name: finalName,
          hospital: hospital ?? oldDoc.hospital,
          phone: phone ?? oldDoc.phone,
          email: email ?? oldDoc.email,
          address: address ?? oldDoc.address,
          dob: dob ?? oldDoc.dob,             // Update DOB
          imagePath: imagePath ?? oldDoc.imagePath, // Update Image
          visualAids: oldDoc.visualAids
        );
        _saveData();
        notifyListeners();
      }
    }
  }

  // Kept for backward compatibility if needed, but updateDoctorInfo is preferred
  void renameDoctor(String categoryId, String doctorId, String newName) {
    updateDoctorInfo(categoryId, doctorId, name: newName);
  }

  void addVisualAid(String categoryId, String doctorId, String aidName) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); doc.visualAids.add(VisualAid(id: DateTime.now().toString(), name: aidName, slidePaths: [], slideNames: [])); _saveData(); notifyListeners(); } }
  void removeVisualAid(String categoryId, String doctorId, String aidId) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); doc.visualAids.removeWhere((aid) => aid.id == aidId); _saveData(); notifyListeners(); } }
  Future<void> addSlide(String categoryId, String doctorId, String visualAidId) async { final List<XFile> images = await _picker.pickMultiImage(); if (images.isNotEmpty) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); for (var image in images) { aid.slidePaths.add(image.path); aid.slideNames.add("Slide ${aid.slidePaths.length}"); } _saveData(); notifyListeners(); } } }
  void removeSlide(String categoryId, String doctorId, String visualAidId, int slideIndex) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); if (aid.slidePaths.isNotEmpty) { aid.slidePaths.removeAt(slideIndex); aid.slideNames.removeAt(slideIndex); _saveData(); notifyListeners(); } } }
  void swapSlides(String categoryId, String doctorId, String visualAidId, int index1, int index2) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); final String tempPath = aid.slidePaths[index1]; aid.slidePaths[index1] = aid.slidePaths[index2]; aid.slidePaths[index2] = tempPath; final String tempName = aid.slideNames[index1]; aid.slideNames[index1] = aid.slideNames[index2]; aid.slideNames[index2] = tempName; _saveData(); notifyListeners(); } }
  void renameSlide(String categoryId, String doctorId, String visualAidId, int slideIndex, String newName) { int catIndex = _categories.indexWhere((cat) => cat.id == categoryId); if (catIndex != -1) { Doctor doc = _categories[catIndex].doctors.firstWhere((d) => d.id == doctorId); VisualAid aid = doc.visualAids.firstWhere((v) => v.id == visualAidId); aid.slideNames[slideIndex] = newName; _saveData(); notifyListeners(); } }

  void addInventoryItem(String name, int qty, String type) { _inventory.add(InventoryItem(id: DateTime.now().toString(), name: name, quantity: qty, type: type)); _saveData(); notifyListeners(); }
  void updateStock(String id, int newQty) { int idx = _inventory.indexWhere((i) => i.id == id); if(idx != -1) { _inventory[idx].quantity = newQty; _saveData(); notifyListeners(); } }
  void deleteInventoryItem(String id) { _inventory.removeWhere((i) => i.id == id); _saveData(); notifyListeners(); }
  void editInventoryItem(String id, String name, int quantity, String type) {
    int idx = _inventory.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _inventory[idx] = InventoryItem(id: id, name: name, quantity: quantity, type: type);
      _saveData();
      notifyListeners();
    }
  }

  void addAppointment(String docId, String docName, DateTime date, String notes) { _appointments.add(Appointment(id: DateTime.now().toString(), doctorId: docId, doctorName: docName, date: date, notes: notes)); _appointments.sort((a,b) => a.date.compareTo(b.date)); _saveData(); notifyListeners(); }
  void deleteAppointment(String id) { _appointments.removeWhere((a) => a.id == id); _saveData(); notifyListeners(); }

  void addExpense(String category, double amount, String notes, DateTime date) { _expenses.add(ExpenseItem(id: DateTime.now().toString(), category: category, amount: amount, date: date, notes: notes)); _expenses.sort((a,b) => b.date.compareTo(a.date)); _saveData(); notifyListeners(); }
  void editExpense(String id, String category, double amount, String notes, DateTime date) {
    int index = _expenses.indexWhere((e) => e.id == id);
    if (index != -1) {
      _expenses[index] = ExpenseItem(id: id, category: category, amount: amount, date: date, notes: notes);
      _saveData();
      notifyListeners();
    }
  }
  void deleteExpense(String id) { _expenses.removeWhere((e) => e.id == id); _saveData(); notifyListeners(); }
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
    Navigator.of(context).push(PageRouteBuilder(opaque: false, barrierDismissible: true, barrierColor: Colors.black.withOpacity(0.1), pageBuilder: (context, animation, secondaryAnimation) { return Stack(children: [BackdropFilter(filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), child: Container(color: Colors.transparent)), GestureDetector(onTap: () => Navigator.pop(context), child: Container(color: Colors.transparent)), Positioned(top: 70, right: 80, child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, -0.1), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)), child: FadeTransition(opacity: animation, child: ClipRRect(borderRadius: BorderRadius.circular(20), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: Container(width: 320, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.6)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [const Text("Notifications", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))), const SizedBox(height: 16), Center(child: Column(children: [Icon(Icons.notifications_off_outlined, size: 40, color: Colors.grey.withOpacity(0.5)), const SizedBox(height: 8), Text("No new notifications", style: TextStyle(color: Colors.grey.shade600, fontSize: 25))]))])))))))]); }));
  }

  void _showEditProfileDialog(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController(text: state.userName);
    final compCtrl = TextEditingController(text: state.companyName);
    final emailCtrl = TextEditingController(text: state.contactEmail);
    final phoneCtrl = TextEditingController(text: state.contactPhone);
    final locCtrl = TextEditingController(text: state.location);

    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
            title: const Text("Edit Profile & Company"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      await state.updateCompanyLogo();
                      if(context.mounted) Navigator.pop(ctx);
                    },
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: state.companyLogoPath != null ? getUniversalImageProvider(state.companyLogoPath!) : null,
                      child: state.companyLogoPath == null ? const Icon(Icons.add_a_photo, color: Colors.grey) : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text("Tap to change logo", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 20),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Your Name", prefixIcon: Icon(Icons.person))),
                  const SizedBox(height: 10),
                  TextField(controller: compCtrl, decoration: const InputDecoration(labelText: "Company Name", prefixIcon: Icon(Icons.business))),
                  const SizedBox(height: 10),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email))),
                  const SizedBox(height: 10),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: "Phone", prefixIcon: Icon(Icons.phone))),
                  const SizedBox(height: 10),
                  TextField(controller: locCtrl, decoration: const InputDecoration(labelText: "Location", prefixIcon: Icon(Icons.location_on))),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text("Cancel")),
              ElevatedButton(
                  onPressed: () {
                    state.updateProfileDetails(
                        name: nameCtrl.text,
                        company: compCtrl.text,
                        email: emailCtrl.text,
                        phone: phoneCtrl.text,
                        loc: locCtrl.text
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text("Save")
              )
            ]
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
              // --- GLASS SIDEBAR (UPDATED DARK THEME) ---
              ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    width: 220,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.6),
                      border: Border(right: BorderSide(color: Colors.white.withOpacity(0.1), width: 0.5)),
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
                                height: 50,
                                width: 150,
                                child: getUniversalImage('assets/logotransp.png', fit: BoxFit.contain)
                            ),
                          ],
                        ),
                        const SizedBox(height: 40),

                        Column(
                          children: [
                            _buildSidebarItem(context, state, "Dashboard", Icons.dashboard_rounded, 'dashboard'),
                            _buildSidebarItem(context, state, "Doctors", Icons.people_alt_rounded, 'doctors'),
                            _buildSidebarItem(context, state, "Schedule", Icons.calendar_today_rounded, 'schedule'),
                            _buildSidebarItem(context, state, "Expenses", Icons.account_balance_wallet_rounded, 'expenses'),
                            _buildSidebarItem(context, state, "Inventory", Icons.inventory_2_rounded, 'inventory'),
                            _buildSidebarItem(context, state, "Analytics", Icons.analytics_rounded, 'analytics'),
                            // REMOVED: Settings item from sidebar
                          ],
                        ),

                        const Spacer(),
                        Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))]
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.white,
                                    backgroundImage: state.companyLogoPath != null ? getUniversalImageProvider(state.companyLogoPath!) : null,
                                    child: state.companyLogoPath == null ? const Icon(Icons.business, color: Colors.black87, size: 20) : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(state.companyName.isNotEmpty ? state.companyName : "Visual Pro", style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.black87), overflow: TextOverflow.ellipsis),
                                        Text(state.userName, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              InkWell(
                                onTap: () async {
                                  await AuthService().logout();
                                  if (context.mounted) Navigator.pushAndRemoveUntil(context, FadeRoute(page: const LoginScreen()), (r) => false);
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFF1A1F36),
                                      borderRadius: BorderRadius.circular(12)
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.logout_rounded, size: 16, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text("Log Out", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                    ],
                                  ),
                                ),
                              )
                            ],
                          ),
                        )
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
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1), width: 0.5)),
                          ),
                          child: Row(
                            children: [
                              if (state.currentView != 'dashboard') ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: 12.0),
                                  child: Text(
                                    _getTitle(state.currentView),
                                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 40),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 0),
                                    child: AnimatedSearchField(onChanged: (val) => state.setSearchQuery(val)),
                                  ),
                                ),
                              ] else ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: 10.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "Welcome, ${state.userName.split(' ').first}",
                                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)),
                                      ),
                                      Text(
                                        "Here's your daily overview.",
                                        style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                              ],

                              const SizedBox(width: 16),
                              IconButton(
                                onPressed: () => _showNotifications(context),
                                icon: const Icon(Icons.notifications_none, color: Colors.black54),
                              ),
                              const SizedBox(width: 24),
                              PopupMenuButton<String>(
                                offset: const Offset(0, 50),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                onSelected: (value) async {
                                  if (value == 'profile') _showEditProfileDialog(context, state);
                                  // LINKED: Settings option works here
                                  if (value == 'settings') state.setView('settings');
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
                                  name: state.userName,
                                  imagePath: state.companyLogoPath,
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
      case 'inventory': return 'Stock Management';
      case 'schedule': return 'Visit Planner';
      case 'analytics': return 'Reports';
      case 'company': return 'Company Profile';
      case 'expenses': return 'Expense Tracker';
      case 'settings': return 'App Settings';
      default: return 'Visual Pro';
    }
  }

  Widget _buildSidebarItem(BuildContext context, AppState state, String title, IconData icon, String viewId) {
    final bool isActive = state.currentView == viewId;

    return Padding(
      key: ValueKey(viewId),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE8EAF6) : const Color(0xFFE8EAF6).withOpacity(0.0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => state.setView(viewId),
            borderRadius: BorderRadius.circular(16),
            focusColor: Colors.transparent,
            hoverColor: Colors.grey.withOpacity(0.05),
            highlightColor: Colors.transparent,
            splashColor: const Color(0xFF3F51B5).withOpacity(0.05),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  AnimatedScale(
                    scale: isActive ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: Icon(
                        icon,
                        size: 20,
                        color: isActive ? const Color(0xFF3F51B5) : Colors.grey.shade600
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                      title,
                      style: GoogleFonts.inter(
                          color: isActive ? const Color(0xFF3F51B5) : Colors.grey.shade600,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 14
                      )
                  ),
                  if (isActive) ...[
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 300),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, val, child) {
                        return Transform.scale(
                          scale: val,
                          child: Container(
                            width: 6, height: 6,
                            decoration: const BoxDecoration(color: Color(0xFF3F51B5), shape: BoxShape.circle),
                          ),
                        );
                      },
                    )
                  ]
                ],
              ),
            ),
          ),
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
        return const InventoryScreen();
      case 'schedule':
        return const ScheduleScreen();
      case 'analytics':
        return const ReportsScreen();
      case 'company':
        return _buildCompanyInfoPage(context, state);
      case 'expenses':
        return const ExpenseScreen();
      case 'settings':
        return const SettingsScreen();
      default:
        return _buildCRMDashboard(context, state);
    }
  }

  Widget _buildCompanyInfoPage(BuildContext context, AppState state) {
    return Center(
        child: SingleChildScrollView(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 500,
                      margin: const EdgeInsets.only(top: 60),
                      padding: const EdgeInsets.fromLTRB(40, 80, 40, 40),
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF1A1F36), Color(0xFF2C3E50)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFF1A1F36).withOpacity(0.5), blurRadius: 40, offset: const Offset(0, 20)),
                          ]
                      ),
                      child: Column(
                        children: [
                          Text(state.companyName, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5)),
                          const SizedBox(height: 8),
                          Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                              child: const Text("Medical Representative Portal", style: TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.bold))
                          ),
                          const SizedBox(height: 40),
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.1))
                            ),
                            child: Column(
                              children: [
                                _buildInfoRow(Icons.person_outline, "Representative", state.userName),
                                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: Colors.white24)),
                                _buildInfoRow(Icons.email_outlined, "Contact", state.contactEmail),
                                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: Colors.white24)),
                                _buildInfoRow(Icons.phone_outlined, "Phone", state.contactPhone),
                                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: Colors.white24)),
                                _buildInfoRow(Icons.location_on_outlined, "Region", state.location),
                                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: Colors.white24)),
                                _buildInfoRow(Icons.verified_user_outlined, "License ID", "MR-2024-8859"),
                              ],
                            ),
                          ),
                          const SizedBox(height: 30),
                          ElevatedButton.icon(
                              onPressed: () => _showEditProfileDialog(context, state),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shadowColor: Colors.transparent,
                                  side: const BorderSide(color: Colors.white54),
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
                              ),
                              icon: const Icon(Icons.edit, size: 18),
                              label: const Text("Edit Company Details")
                          )
                        ],
                      ),
                    ),
                    Positioned(
                      top: 0,
                      child: Container(
                        width: 120, height: 120,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                            color: const Color(0xFF1A1F36),
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))]
                        ),
                        child: ClipOval(
                          child: state.companyLogoPath != null
                              ? getUniversalImage(state.companyLogoPath!, fit: BoxFit.cover)
                              : Container(
                              color: Colors.white10,
                              child: const Icon(Icons.business, size: 50, color: Colors.white70)
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ]
          ),
        )
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.blue.shade200, size: 18),
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(label, style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w600))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
      ],
    );
  }

  Widget _buildCRMDashboard(BuildContext context, AppState state) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final todayCount = state.appointments.where((a) =>
    a.date.year == now.year && a.date.month == now.month && a.date.day == now.day
    ).length;
    final displayVisits = state.appointments.where((a) => a.date.isAfter(startOfToday)).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CRMStatCard(title: "Covered Doctors", value: "${state.totalDoctors}", subtitle: "Target Territory", icon: Icons.person_pin_circle_outlined, color: const Color(0xFF2196F3)),
              const SizedBox(width: 20),
              CRMStatCard(title: "Today's Plan", value: "$todayCount Visits", subtitle: "Scheduled", icon: Icons.calendar_today, color: const Color(0xFF4CAF50)),
              const SizedBox(width: 20),
              CRMStatCard(title: "Inventory", value: "${state.inventory.length}", subtitle: "Items in Stock", icon: Icons.inventory_2_outlined, color: const Color(0xFFFF9800)),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Upcoming Visits", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            InkWell(
                              onTap: () => state.setView('schedule'),
                              child: const Text("View Calendar", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600, fontSize: 13)),
                            )
                          ],
                        ),
                        const SizedBox(height: 20),
                        Expanded(
                          child: displayVisits.isEmpty
                              ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.event_available_rounded, size: 48, color: Colors.indigo.withOpacity(0.2)),
                                  const SizedBox(height: 12),
                                  Text("No upcoming visits scheduled.", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                      onPressed: () => state.setView('schedule'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.indigo, elevation: 0, side: BorderSide(color: Colors.indigo.shade100)),
                                      child: const Text("Plan Schedule")
                                  )
                                ],
                              ),
                            ),
                          )
                              : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: displayVisits.length,
                            itemBuilder: (context, index) {
                              final appt = displayVisits[index];
                              final timeStr = "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";
                              return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: _buildUpcomingCard(
                                      appt.doctorName,
                                      "${appt.date.day}/${appt.date.month} @ $timeStr • ${appt.notes}",
                                      Colors.blue.shade50,
                                      Colors.blue
                                  )
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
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
                        _buildActionBtn(Icons.add, "Log Visit", onTap: () => state.setView('doctors')),
                        const SizedBox(height: 10),
                        _buildActionBtn(Icons.calendar_month, "Schedule Visit", onTap: () => state.setView('schedule')),
                        const SizedBox(height: 10),
                        _buildActionBtn(Icons.inventory, "Check Stock", onTap: () => state.setView('inventory')),
                        const SizedBox(height: 10),
                        _buildActionBtn(Icons.account_balance_wallet, "Add Expense", onTap: () => state.setView('expenses')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _buildDoctorsList(BuildContext context, AppState state) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                          },
                        ),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: state.categories.length,
                          itemBuilder: (context, index) {
                            final cat = state.categories[index];
                            final isSel = state.selectedCategoryId == cat.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: GestureDetector(
                                onLongPress: () {
                                  showDialog(
                                      context: context,
                                      builder: (ctx) => SimpleDialog(
                                        title: Text("Manage '${cat.name}'", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        children: [
                                          SimpleDialogOption(
                                            onPressed: () {
                                              Navigator.pop(ctx);
                                              _showInputDialog(context, "Rename Category", (val) => state.renameCategory(cat.id, val), initialValue: cat.name);
                                            },
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 20),
                                              child: Row(children: [Icon(Icons.edit, size: 20, color: Colors.blue), SizedBox(width: 12), Text("Rename Category")]),
                                            ),
                                          ),
                                          const Divider(),
                                          SimpleDialogOption(
                                            onPressed: () {
                                              Navigator.pop(ctx);
                                              showDialog(
                                                  context: context,
                                                  builder: (delCtx) => AlertDialog(
                                                    title: const Text("Delete Category?"),
                                                    content: Text("Are you sure you want to delete '${cat.name}'?"),
                                                    actions: [
                                                      TextButton(onPressed: () => Navigator.pop(delCtx), child: const Text("Cancel")),
                                                      TextButton(onPressed: () { state.removeCategory(cat.id); Navigator.pop(delCtx); }, child: const Text("Delete", style: TextStyle(color: Colors.red))),
                                                    ],
                                                  )
                                              );
                                            },
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 20),
                                              child: Row(children: [Icon(Icons.delete_outline, size: 20, color: Colors.red), SizedBox(width: 12), Text("Delete Category", style: TextStyle(color: Colors.red))]),
                                            ),
                                          ),
                                        ],
                                      )
                                  );
                                },
                                child: ChoiceChip(
                                  label: Text(cat.name),
                                  selected: isSel,
                                  onSelected: (v) => state.selectCategory(cat.id),
                                  selectedColor: const Color(0xFFE3F2FD),
                                  backgroundColor: Colors.white.withOpacity(0.8),
                                  labelStyle: TextStyle(
                                      color: isSel ? const Color(0xFF1565C0) : Colors.black87,
                                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal
                                  ),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(color: isSel ? Colors.blue.withOpacity(0.2) : Colors.grey.shade200)
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: "Add New Category",
                    child: InkWell(
                      onTap: () => _showInputDialog(context, "New Category", (v) => state.addCategory(v)),
                      borderRadius: BorderRadius.circular(25),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.blue.withOpacity(0.3))
                        ),
                        child: const Icon(Icons.add, color: Colors.blue),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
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
                          ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: displayedDoctors.length,
                              itemBuilder: (context, index) {
                                final doc = displayedDoctors[index];
                                final parentCat = doctorCategoryMap[doc.id]!;
                                final hospitals = ["City Heart Centre", "Hope Clinic", "General Hospital", "Patel Clinic"];
                                final visits = ["2 days ago", "1 week ago", "Yesterday", "Today"];
                                final hospital = hospitals[index % hospitals.length];
                                final visit = visits[index % visits.length];

                                return HoverCard(
                                  // CHANGED: NAVIGATE TO NEW DOCTOR PROFILE SCREEN
                                  onTap: () => Navigator.push(context, FadeRoute(page: DoctorProfileScreen(category: parentCat, doctor: doc))),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                    decoration: BoxDecoration(
                                        border: Border(bottom: BorderSide(color: Colors.grey.shade50)),
                                        gradient: LinearGradient(
                                            colors: [Colors.white.withOpacity(0.5), Colors.blue.withOpacity(0.01)],
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight
                                        )
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Row(
                                            children: [
                                              // UPDATED: Show Profile Pic if available, else show Initial
                                              CircleAvatar(
                                                radius: 18,
                                                backgroundColor: Colors.blue.shade50,
                                                backgroundImage: doc.imagePath != null ? getUniversalImageProvider(doc.imagePath!) : null,
                                                child: doc.imagePath == null
                                                  ? Text(doc.name.substring(0,1), style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14))
                                                  : null,
                                              ),
                                              const SizedBox(width: 12),
                                              Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1F36))),
                                            ],
                                          ),
                                        ),
                                        Expanded(flex: 2, child: Text(parentCat.name, style: const TextStyle(fontSize: 13, color: Colors.black87))),
                                        Expanded(flex: 2, child: Text(hospital, style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
                                        Expanded(flex: 2, child: Text(visit, style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
                                        SizedBox(
                                          width: 40,
                                          child: PopupMenuButton<String>(
                                              icon: Icon(Icons.more_horiz, color: Colors.grey.shade400, size: 20),
                                              onSelected: (v) {
                                                if (v == 'delete') state.removeDoctor(parentCat.id, doc.id);
                                                // Updated rename to use the new dialog logic if needed, or kept simple
                                                if (v == 'rename') _showInputDialog(context, "Rename Doctor", (val) => state.updateDoctorInfo(parentCat.id, doc.id, name: val), initialValue: doc.name);
                                              },
                                              itemBuilder: (c) => [
                                                const PopupMenuItem(value: 'rename', child: Row(children: [Icon(Icons.edit, size: 16, color: Colors.blue), SizedBox(width: 8), Text("Rename")])),
                                                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))]))
                                              ]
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
        ),
        Positioned(
          bottom: 32, right: 32,
          child: InkWell(
            onTap: () => _showInputDialog(context, "New Doctor Name", (val) => state.addDoctor(state.selectedCategoryId!, val)),
            borderRadius: BorderRadius.circular(30),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 48, padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(color: const Color(0xFFFF7043).withOpacity(0.8), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withOpacity(0.3)), boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))]),
                  child: Row(mainAxisSize: MainAxisSize.min, children: const [Icon(Icons.add, color: Colors.white, size: 20), SizedBox(width: 8), Text("Add Doctor", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))]),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// --- DOCTOR PROFILE SCREEN (Replaces VisualAidListScreen) ---
class DoctorProfileScreen extends StatefulWidget {
  final Category category; final Doctor doctor;
  const DoctorProfileScreen({required this.category, required this.doctor, super.key});
  @override State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showEditDoctorDialog(BuildContext context, AppState state, Doctor doc) {
    final nameCtrl = TextEditingController(text: doc.name);
    final hospCtrl = TextEditingController(text: doc.hospital);
    final phoneCtrl = TextEditingController(text: doc.phone);
    final emailCtrl = TextEditingController(text: doc.email);
    final addrCtrl = TextEditingController(text: doc.address);
    final dobCtrl = TextEditingController(text: doc.dob);
    String? tempImagePath = doc.imagePath;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text("Edit Doctor Details"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // IMAGE PICKER
                  GestureDetector(
                    onTap: () async {
                      final XFile? image = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        setState(() => tempImagePath = image.path);
                      }
                    },
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: tempImagePath != null ? getUniversalImageProvider(tempImagePath!) : null,
                      child: tempImagePath == null
                        ? const Icon(Icons.add_a_photo, color: Colors.grey, size: 24)
                        : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text("Tap to change photo", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 16),

                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Name", prefixIcon: Icon(Icons.person))),
                  const SizedBox(height: 10),
                  TextField(controller: hospCtrl, decoration: const InputDecoration(labelText: "Hospital / Clinic", prefixIcon: Icon(Icons.local_hospital))),
                  const SizedBox(height: 10),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: "Phone", prefixIcon: Icon(Icons.phone))),
                  const SizedBox(height: 10),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email))),
                  const SizedBox(height: 10),
                  TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: "Address / Room No", prefixIcon: Icon(Icons.location_on))),
                  const SizedBox(height: 10),
                  // DATE OF BIRTH PICKER
                  TextField(
                    controller: dobCtrl,
                    decoration: const InputDecoration(labelText: "Date of Birth", prefixIcon: Icon(Icons.cake)),
                    readOnly: true,
                    onTap: () async {
                      DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(1950),
                        lastDate: DateTime.now()
                      );
                      if (pickedDate != null) {
                        setState(() {
                          dobCtrl.text = "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () {
                  state.updateDoctorInfo(
                    widget.category.id,
                    doc.id,
                    name: nameCtrl.text,
                    hospital: hospCtrl.text,
                    phone: phoneCtrl.text,
                    email: emailCtrl.text,
                    address: addrCtrl.text,
                    dob: dobCtrl.text,
                    imagePath: tempImagePath
                  );
                  Navigator.pop(ctx);
                },
                child: const Text("Save Changes")
              )
            ],
          );
        }
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    Category currentCat; Doctor currentDoc;
    try {
      currentCat = state.categories.firstWhere((c) => c.id == widget.category.id);
      currentDoc = currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id);
    } catch (e) { return const SizedBox(); }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.call, color: Colors.green),
                                tooltip: "Call ${currentDoc.phone}",
                                onPressed: () => currentDoc.phone.isNotEmpty ? launchUrl(Uri.parse("tel:${currentDoc.phone}")) : null
                              ),
                              IconButton(
                                icon: const Icon(Icons.mail, color: Colors.blue),
                                tooltip: "Email ${currentDoc.email}",
                                onPressed: () => currentDoc.email.isNotEmpty ? launchUrl(Uri.parse("mailto:${currentDoc.email}")) : null
                              ),
                              IconButton(
                                icon: const Icon(Icons.map, color: Colors.orange),
                                onPressed: () {}
                              ),
                              // ADDED: Edit Profile Button
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.edit_note, color: Colors.indigo, size: 28),
                                tooltip: "Edit Profile",
                                onPressed: () => _showEditDoctorDialog(context, state, currentDoc),
                              ),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Hero(
                            tag: "avatar_${currentDoc.id}",
                            child: CircleAvatar(
                              radius: 40,
                              backgroundColor: Colors.blue.shade50,
                              // SHOW IMAGE IF AVAILABLE
                              backgroundImage: currentDoc.imagePath != null ? getUniversalImageProvider(currentDoc.imagePath!) : null,
                              child: currentDoc.imagePath == null
                                ? Text(currentDoc.name.substring(0,1), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue))
                                : null,
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // UPDATED: Name and Edit Icon
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        currentDoc.name,
                                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)),
                                        overflow: TextOverflow.ellipsis
                                      )
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => _showEditDoctorDialog(context, state, currentDoc),
                                      child: const Icon(Icons.edit, size: 18, color: Colors.grey),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                                      child: Text(currentCat.name, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600, fontSize: 12)),
                                    ),
                                    const SizedBox(width: 12),
                                    const Icon(Icons.local_hospital, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    // UPDATED: Use real hospital data
                                    Expanded(
                                      child: Text(
                                        currentDoc.hospital.isNotEmpty ? currentDoc.hospital : "No Hospital Info",
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      )
                                    ),
                                  ],
                                ),
                                if (currentDoc.address.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Expanded(child: Text(currentDoc.address, style: TextStyle(color: Colors.grey.shade600, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                      ],
                                    ),
                                  ),
                                // DISPLAY DOB IF AVAILABLE
                                if (currentDoc.dob.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.cake, size: 14, color: Colors.pinkAccent),
                                        const SizedBox(width: 4),
                                        Text("Born: ${currentDoc.dob}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: const Color(0xFFF8F9FE), borderRadius: BorderRadius.circular(16)),
                            child: Column(
                              children: [
                                const Text("Visits This Month", style: TextStyle(fontSize: 12, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text("${Random().nextInt(5) + 1}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo)),
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 24),
                      TabBar(
                        controller: _tabController,
                        labelColor: Colors.indigo,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: Colors.indigo,
                        tabs: const [
                          Tab(text: "Visual Aids", icon: Icon(Icons.slideshow_rounded)),
                          Tab(text: "Timeline & History", icon: Icon(Icons.history_rounded)),
                        ],
                      )
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildVisualAidsTab(context, state, currentCat, currentDoc),
                      _buildHistoryTab(state, currentDoc),
                    ],
                  ),
                )
              ],
            ),
          )
        ],
      ),
      floatingActionButton: _tabController.index == 0 ? FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4E5AE8),
        icon: const Icon(Icons.create_new_folder_rounded, color: Colors.white),
        label: const Text("New Folder", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _showInputDialog(context, "Visual Aid Name", (val) => state.addVisualAid(widget.category.id, widget.doctor.id, val)),
      ) : null,
    );
  }

  Widget _buildVisualAidsTab(BuildContext context, AppState state, Category cat, Doctor doc) {
    if (doc.visualAids.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(padding: const EdgeInsets.all(30), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))]), child: PulseIcon(icon: Icons.folder_off_rounded, size: 60, color: Colors.indigo.shade100)),
            const SizedBox(height: 20),
            Text("No presentations yet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
            Text("Create a new folder to get started", style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
          ],
        ),
      );
    }
    return GridView.builder(
        padding: const EdgeInsets.all(24),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, childAspectRatio: 0.85, crossAxisSpacing: 20, mainAxisSpacing: 20),
        itemCount: doc.visualAids.length,
        itemBuilder: (context, index) {
          final aid = doc.visualAids[index];
          return StaggeredItem(
            index: index,
            child: HoverCard(
              onTap: () => Navigator.push(context, FadeRoute(page: VisualAidDetailScreen(category: cat, doctor: doc, visualAid: aid))),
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
                            child: Container(width: 80, height: 80, decoration: const BoxDecoration(color: Color(0xFFF0F4FF), shape: BoxShape.circle), child: const Icon(Icons.folder_special_rounded, size: 36, color: Color(0xFF4E5AE8))),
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
                              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(6)), child: Text("${aid.slidePaths.length} Slides", style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w600))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 8, right: 8,
                    child: PopupMenuButton<String>(
                      icon: Icon(Icons.more_horiz_rounded, color: Colors.grey.shade400),
                      onSelected: (val) { if(val == 'delete') state.removeVisualAid(cat.id, doc.id, aid.id); },
                      itemBuilder: (context) => [const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, color: Colors.red, size: 18), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))]))],
                    ),
                  )
                ],
              ),
            ),
          );
        }
    );
  }

  Widget _buildHistoryTab(AppState state, Doctor doc) {
    final history = state.reports.where((r) => r.doctorName == doc.name).toList();

    if(history.isEmpty) {
      return Center(child: Text("No visit history found.", style: TextStyle(color: Colors.grey.shade400)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final item = history[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.indigo, shape: BoxShape.circle)),
                  Container(width: 2, height: 60, color: Colors.grey.shade200),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Visual Aid: ${item.visualAidName}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text("${item.date.day}/${item.date.month}/${item.date.year}", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text("Duration: ${item.durationSeconds} seconds", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }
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
    // This screen is mostly superseded by DoctorProfileScreen but kept for compatibility
    return Container();
  }
}

class VisualAidDetailScreen extends StatefulWidget {
  final Category category; final Doctor doctor; final VisualAid visualAid;
  const VisualAidDetailScreen({required this.category, required this.doctor, required this.visualAid, super.key});
  @override State<VisualAidDetailScreen> createState() => _VisualAidDetailScreenState();
}

class _VisualAidDetailScreenState extends State<VisualAidDetailScreen> {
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
            IconButton(icon: const Icon(Icons.slideshow_rounded, size: 32, color: Colors.indigo), onPressed: () => _startPresentation(context, currentAid), tooltip: "Start Presentation"),
            const SizedBox(width: 12)
          ]
      ),
      floatingActionButton: FloatingActionButton.extended(icon: const Icon(Icons.add_photo_alternate_rounded), label: const Text("Upload Slides"), onPressed: () { state.addSlide(widget.category.id, widget.doctor.id, widget.visualAid.id); }),
      body: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Manage Slides (${currentAid.slidePaths.length})", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)), Text("Tap Name to Rename", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 12))])),
        Expanded(child: GridView.builder(padding: const EdgeInsets.all(12), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, crossAxisSpacing: 8, mainAxisSpacing: 16, childAspectRatio: 1.1), itemCount: currentAid.slidePaths.length, itemBuilder: (context, index) {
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

        Positioned(
            bottom: 30, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]
                ),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          iconSize: 24,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.arrow_circle_left_rounded, color: _current > 0 ? Colors.white : Colors.white24),
                          onPressed: () => _controller.previousPage()
                      ),
                      const SizedBox(width: 12),
                      Text(
                          widget.visualAid.slideNames[_current],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                          iconSize: 24,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                    SizedBox(height: 320, child: SimpleBarChart(values: chartData)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),
            const StaggeredItem(index: 1, child: Text("Recent History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36)))),
            const SizedBox(height: 16),

            state.reports.isEmpty
                ? StaggeredItem(
              index: 2,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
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
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.person_rounded, color: Color(0xFF4E5AE8), size: 20),
                          ),
                          const SizedBox(width: 16),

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

// --- INVENTORY SCREEN ---
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _filterType = "All";
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final filteredItems = state.inventory.where((item) {
      final matchesType = _filterType == "All" || item.type == _filterType;
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesType && matchesSearch;
    }).toList();

    final totalItems = state.inventory.length;
    final lowStockCount = state.inventory.where((i) => i.quantity < 10).length;
    final totalQuantity = state.inventory.fold(0, (sum, i) => sum + i.quantity);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditItemDialog(context, state),
        label: const Text("Add New Item"),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildSummaryStatCard("Total Items", "$totalItems", Icons.category_outlined, Colors.blue),
                const SizedBox(width: 20),
                _buildSummaryStatCard("Low Stock", "$lowStockCount", Icons.warning_amber_rounded, Colors.orange, isAlert: lowStockCount > 0),
                const SizedBox(width: 20),
                _buildSummaryStatCard("Total Stock", "$totalQuantity", Icons.numbers, Colors.purple),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Search inventory...",
                        icon: Icon(Icons.search, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Container(
                  height: 50,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    children: ["All", "Sample", "Gift", "Flyer"].map((filter) {
                      final isSelected = _filterType == filter;
                      return GestureDetector(
                        onTap: () => setState(() => _filterType = filter),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.indigo : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                                color: isSelected ? Colors.white : Colors.grey.shade600,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                fontSize: 13
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )
              ],
            ),
            const SizedBox(height: 32),
            if (filteredItems.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 64, color: Colors.indigo.withOpacity(0.2)),
                      const SizedBox(height: 16),
                      Text("No items found", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 300,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 24,
                  mainAxisSpacing: 24,
                ),
                itemCount: filteredItems.length,
                itemBuilder: (context, index) {
                  final item = filteredItems[index];
                  return StaggeredItem(index: index, child: _buildInventoryCard(context, state, item));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStatCard(String title, String value, IconData icon, Color color, {bool isAlert = false}) {
    return Expanded(
      child: Container(
        height: 100,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isAlert ? Border.all(color: Colors.red.withOpacity(0.3), width: 2) : null,
          boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isAlert ? Colors.red : const Color(0xFF1A1F36))),
                Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryCard(BuildContext context, AppState state, InventoryItem item) {
    final isLow = item.quantity < 10;
    Color typeColor;
    IconData typeIcon;

    switch (item.type) {
      case 'Gift': typeColor = Colors.purple; typeIcon = Icons.card_giftcard; break;
      case 'Flyer': typeColor = Colors.orange; typeIcon = Icons.article_outlined; break;
      default: typeColor = Colors.blue; typeIcon = Icons.medication_outlined; break;
    }
    final progress = (item.quantity / 100).clamp(0.0, 1.0);

    return HoverCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: typeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(typeIcon, color: typeColor, size: 24),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade400),
                  onSelected: (val) {
                    if (val == 'edit') _showAddEditItemDialog(context, state, item: item);
                    if (val == 'delete') state.deleteInventoryItem(item.id);
                  },
                  itemBuilder: (c) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16, color: Colors.blue), SizedBox(width: 8), Text("Edit")])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text("Delete", style: TextStyle(color: Colors.red))])),
                  ],
                )
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                    child: Text(item.type.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade600, letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Stock: ${item.quantity}", style: TextStyle(fontWeight: FontWeight.bold, color: isLow ? Colors.red : Colors.green)),
                    if (isLow) const Text("Low Stock", style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(isLow ? Colors.red : typeColor),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStockBtn(Icons.remove, () {
                      if (item.quantity > 0) state.updateStock(item.id, item.quantity - 1);
                    }),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () => _showDispenseDialog(context, state, item),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                          child: const Text("Dispense", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStockBtn(Icons.add, () {
                      state.updateStock(item.id, item.quantity + 1);
                    }),
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStockBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: Colors.indigo),
      ),
    );
  }

  void _showAddEditItemDialog(BuildContext context, AppState state, {InventoryItem? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: isEdit ? item.name : "");
    final qtyCtrl = TextEditingController(text: isEdit ? item.quantity.toString() : "0");
    String type = isEdit ? item.type : 'Sample';

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (context, setSt) => AlertDialog(
        title: Text(isEdit ? "Edit Item" : "Add Inventory Item"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Item Name", prefixIcon: Icon(Icons.label_outline))),
          const SizedBox(height: 12),
          TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: "Quantity", prefixIcon: Icon(Icons.numbers)), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: "Type", prefixIcon: Icon(Icons.category_outlined)),
              items: ['Sample', 'Gift', 'Flyer'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setSt(() => type = v!)
          )
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(onPressed: () {
            if(nameCtrl.text.isNotEmpty && qtyCtrl.text.isNotEmpty) {
              if (isEdit) {
                state.editInventoryItem(item.id, nameCtrl.text, int.parse(qtyCtrl.text), type);
              } else {
                state.addInventoryItem(nameCtrl.text, int.parse(qtyCtrl.text), type);
              }
              Navigator.pop(ctx);
            }
          }, child: Text(isEdit ? "Save Changes" : "Add Item"))
        ],
      ),
    ));
  }

  void _showDispenseDialog(BuildContext context, AppState state, InventoryItem item) {
    final qtyCtrl = TextEditingController(text: "1");
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text("Dispense ${item.name}"),
      content: TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: "Quantity to Dispense", suffixText: "units"), keyboardType: TextInputType.number, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          int q = int.tryParse(qtyCtrl.text) ?? 0;
          if (q > 0 && q <= item.quantity) { state.updateStock(item.id, item.quantity - q); Navigator.pop(ctx); }
        }, child: const Text("Dispense"))
      ],
    ));
  }
}

// --- SCHEDULE SCREEN ---
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final today = DateTime.now();
    final dailyAppointments = state.appointments.where((a) => _isSameDay(a.date, _selectedDate)).toList();
    dailyAppointments.sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddApptDialog(context, state, _selectedDate),
        label: const Text("Schedule Visit"),
        icon: const Icon(Icons.add_alarm_rounded),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Row(
        children: [
          Container(
            width: 90,
            margin: const EdgeInsets.fromLTRB(16, 32, 0, 32),
            decoration: BoxDecoration(
                color: const Color(0xFF1A1F36),
                borderRadius: BorderRadius.circular(45),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 4))]
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(
                    "${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][_selectedDate.month-1]}",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: 30,
                    itemBuilder: (context, index) {
                      final date = today.add(Duration(days: index));
                      final isSelected = _isSameDay(date, _selectedDate);
                      final hasEvent = state.appointments.any((a) => _isSameDay(a.date, date));

                      return GestureDetector(
                        onTap: () => setState(() => _selectedDate = date),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF4E5AE8) : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF4E5AE8).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))] : null
                          ),
                          child: Column(children: [
                            Text(
                                ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"][date.weekday-1],
                                style: TextStyle(fontSize: 10, color: isSelected ? Colors.white : Colors.white54, fontWeight: FontWeight.w600)
                            ),
                            const SizedBox(height: 4),
                            Text(
                                "${date.day}",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isSelected ? Colors.white : Colors.white70)
                            ),
                            if (hasEvent && !isSelected)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 4, height: 4,
                                decoration: const BoxDecoration(color: Color(0xFF4E5AE8), shape: BoxShape.circle),
                              )
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _isSameDay(_selectedDate, today) ? "Today's Schedule" : "Planned Visits",
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))
                          ),
                          Text(
                              "${dailyAppointments.length} visits • ${_selectedDate.day} ${_selectedDate.month}/${_selectedDate.year}",
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 14)
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: dailyAppointments.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.5), shape: BoxShape.circle),
                            child: Icon(Icons.event_available_rounded, size: 64, color: Colors.indigo.withOpacity(0.2))
                        ),
                        const SizedBox(height: 16),
                        Text(
                            "No visits planned for this day",
                            style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500, fontSize: 16)
                        ),
                        TextButton(
                            onPressed: () => _showAddApptDialog(context, state, _selectedDate),
                            child: const Text("Add Visit +")
                        )
                      ],
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.all(32),
                    itemCount: dailyAppointments.length,
                    itemBuilder: (context, index) {
                      final appt = dailyAppointments[index];
                      final timeStr = "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";

                      return StaggeredItem(
                        index: index,
                        child: HoverCard(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.6)),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))]
                            ),
                            child: Row(
                              children: [
                                Column(
                                  children: [
                                    Text(timeStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A1F36))),
                                    const SizedBox(height: 4),
                                    Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(4)),
                                        child: const Text("Visit", style: TextStyle(fontSize: 10, color: Colors.indigo, fontWeight: FontWeight.bold))
                                    )
                                  ],
                                ),
                                const SizedBox(width: 24),
                                Container(width: 2, height: 50, color: Colors.grey.shade100),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(appt.doctorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1A1F36))),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(Icons.notes_rounded, size: 14, color: Colors.grey.shade500),
                                          const SizedBox(width: 6),
                                          Expanded(child: Text(appt.notes, style: TextStyle(color: Colors.grey.shade600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                        ],
                                      )
                                    ],
                                  ),
                                ),
                                IconButton(
                                    icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 28),
                                    tooltip: "Complete Visit",
                                    onPressed: () {
                                      state.deleteAppointment(appt.id);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Visit marked as complete!"), duration: Duration(seconds: 1)));
                                    }
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                    icon: Icon(Icons.delete_outline_rounded, color: Colors.grey.shade400),
                                    onPressed: () => state.deleteAppointment(appt.id)
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  void _showAddApptDialog(BuildContext context, AppState state, DateTime initialDate) {
    final noteCtrl = TextEditingController();
    DateTime selectedDate = initialDate;
    TimeOfDay selectedTime = TimeOfDay.now();
    Doctor? selectedDoc;
    List<Doctor> allDocs = state.categories.expand((c) => c.doctors).toList();

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
        builder: (context, setSt) {
          return AlertDialog(
            title: const Text("Schedule New Visit"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButton<Doctor>(
                      hint: const Text("Select Doctor"),
                      value: selectedDoc,
                      isExpanded: true,
                      items: allDocs.map((d) => DropdownMenuItem(value: d, child: Text(d.name))).toList(),
                      onChanged: (d) => setSt(() => selectedDoc = d)
                  ),
                  const SizedBox(height: 20),
                  const Text("Date & Time", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final d = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)));
                            if(d != null) setSt(() => selectedDate = d);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
                            child: Row(children: [const Icon(Icons.calendar_today, size: 16), const SizedBox(width: 8), Text("${selectedDate.day}/${selectedDate.month}/${selectedDate.year}")]),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final t = await showTimePicker(context: context, initialTime: selectedTime);
                            if(t != null) setSt(() => selectedTime = t);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
                            child: Row(children: [const Icon(Icons.access_time, size: 16), const SizedBox(width: 8), Text(selectedTime.format(context))]),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(labelText: "Visit Purpose / Notes", border: OutlineInputBorder(), hintText: "e.g., Deliver samples,Discuss Cardio")
                  )
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
              ElevatedButton(onPressed: () {
                if(selectedDoc != null) {
                  final finalDateTime = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
                  state.addAppointment(selectedDoc!.id, selectedDoc!.name, finalDateTime, noteCtrl.text);
                  Navigator.pop(ctx);
                }
              }, child: const Text("Schedule"))
            ],
          );
        }
    ));
  }
}

// --- EXPENSE SCREEN ---
class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    final today = DateTime.now();
    final dailyExpenses = state.expenses.where((e) => _isSameDay(e.date, _selectedDate)).toList();
    double totalSpent = dailyExpenses.fold(0, (sum, item) => sum + item.amount);

    Map<String, double> categoryTotals = {};
    for (var e in dailyExpenses) {
      categoryTotals[e.category] = (categoryTotals[e.category] ?? 0) + e.amount;
    }
    List<double> chartValues = categoryTotals.values.toList();
    List<Color> chartColors = categoryTotals.keys.map((c) => _getColorForCategory(c)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1A1F36), Color(0xFF2C3E50)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: const Color(0xFF1A1F36).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))]
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Daily Expenses", style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.w500)),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1))),
                                icon: const Icon(Icons.chevron_left, color: Colors.white70),
                                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                              ),
                              const SizedBox(width: 8),
                              Text(_isSameDay(_selectedDate, today) ? "Today" : "${_selectedDate.day}/${_selectedDate.month}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () => setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1))),
                                icon: const Icon(Icons.chevron_right, color: Colors.white70),
                                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                              ),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text("₹${totalSpent.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(children: [const Icon(Icons.verified_user, color: Colors.greenAccent, size: 16), const SizedBox(width: 4), Text("Reimbursable", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12))])
                    ],
                  ),
                ),
                if (chartValues.isNotEmpty) ...[
                  const SizedBox(width: 24),
                  Container(width: 1, height: 80, color: Colors.white10),
                  const SizedBox(width: 24),
                  SizedBox(
                    height: 80, width: 80,
                    child: CustomPaint(
                      painter: DonutChartPainter(values: chartValues, colors: chartColors),
                    ),
                  ),
                ]
              ],
            ),
          ),
          _buildQuickAddRow(context, state),
          Expanded(
            child: dailyExpenses.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.receipt_long_rounded, size: 64, color: Colors.indigo.withOpacity(0.1)), const SizedBox(height: 16), Text("No expenses for this date", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500))]))
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              itemCount: dailyExpenses.length,
              itemBuilder: (context, index) {
                final expense = dailyExpenses[index];
                return Dismissible(
                  key: Key(expense.id),
                  onDismissed: (_) => state.deleteExpense(expense.id),
                  background: Container(margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(16)), alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: Icon(Icons.delete_outline, color: Colors.red.shade700)),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0,4))]),
                    child: Row(
                      children: [
                        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _getColorForCategory(expense.category).withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(_getIconForCategory(expense.category), color: _getColorForCategory(expense.category))),
                        const SizedBox(width: 16),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(expense.category, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A1F36))), if(expense.notes.isNotEmpty) Text(expense.notes, style: const TextStyle(color: Colors.grey, fontSize: 12))])),
                        Text("₹${expense.amount.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1A1F36))),
                        PopupMenuButton<String>(icon: const Icon(Icons.more_vert, color: Colors.grey), onSelected: (value) { if (value == 'edit') _showEditExpenseDialog(context, state, expense); if (value == 'delete') state.deleteExpense(expense.id); }, itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[const PopupMenuItem<String>(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18, color: Colors.blue), SizedBox(width: 8), Text('Edit')])), const PopupMenuItem<String>(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))]))]),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _getColorForCategory(String cat) {
    switch(cat) {
      case 'Auto': return Colors.amber;
      case 'Cab': return Colors.orange;
      case 'Fuel': return Colors.redAccent;
      case 'Food': return Colors.green;
      case 'Hotel': return Colors.purple;
      case 'Print': return Colors.blue;
      default: return Colors.grey;
    }
  }

  IconData _getIconForCategory(String cat) {
    switch(cat) {
      case 'Auto': return Icons.electric_rickshaw;
      case 'Cab': return Icons.local_taxi;
      case 'Fuel': return Icons.local_gas_station;
      case 'Food': return Icons.restaurant;
      case 'Hotel': return Icons.hotel;
      case 'Print': return Icons.print;
      default: return Icons.attach_money;
    }
  }

  Widget _buildQuickAddRow(BuildContext context, AppState state) {
    final categories = ['Auto', 'Cab', 'Food', 'Fuel', 'Hotel', 'Print'];
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                InkWell(
                  onTap: () => _showAddExpenseDialog(context, state, preSelectedCategory: cat),
                  child: Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                    child: Icon(_getIconForCategory(cat), color: _getColorForCategory(cat)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(cat, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A1F36)))
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddExpenseDialog(BuildContext context, AppState state, {String? preSelectedCategory}) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String category = preSelectedCategory ?? 'Auto';
    final categories = ['Auto', 'Cab', 'Fuel', 'Food', 'Hotel', 'Print', 'Other'];

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          title: Text("Add $category Expense"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if(preSelectedCategory == null)
                DropdownButtonFormField<String>(value: category, items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setSt(() => category = v!), decoration: const InputDecoration(labelText: "Category")),
              TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: "Amount (₹)"), keyboardType: TextInputType.number, autofocus: true),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: "Notes (Optional)")),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(onPressed: () { final amt = double.tryParse(amountCtrl.text); if (amt != null) { state.addExpense(category, amt, noteCtrl.text, _selectedDate); Navigator.pop(ctx); }}, child: const Text("Add"))
          ],
        )
    ));
  }

  void _showEditExpenseDialog(BuildContext context, AppState state, ExpenseItem expense) {
    final amountCtrl = TextEditingController(text: expense.amount.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: expense.notes);
    String category = expense.category;
    final categories = ['Auto', 'Cab', 'Fuel', 'Food', 'Hotel', 'Print', 'Other'];
    if (!categories.contains(category)) category = 'Other';

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          title: const Text("Edit Expense"),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(value: category, items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setSt(() => category = v!), decoration: const InputDecoration(labelText: "Category")),
            TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: "Amount (₹)"), keyboardType: TextInputType.number),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: "Notes (Optional)")),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")), ElevatedButton(onPressed: () { final amt = double.tryParse(amountCtrl.text); if (amt != null) { state.editExpense(expense.id, category, amt, noteCtrl.text, expense.date); Navigator.pop(ctx); }}, child: const Text("Save"))],
        )
    ));
  }
}

// --- SETTINGS SCREEN ---
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _notifications = true;
  bool _biometric = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Preferences", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))]),
              child: Column(
                children: [
                  _buildSwitchTile("Dark Mode", "Use dark theme across the app", _darkMode, (v) => setState(() => _darkMode = v), Icons.dark_mode_outlined),
                  const Divider(),
                  _buildSwitchTile("Notifications", "Receive updates about visits", _notifications, (v) => setState(() => _notifications = v), Icons.notifications_none_rounded),
                  const Divider(),
                  _buildSwitchTile("Biometric Login", "Use FaceID / Fingerprint", _biometric, (v) => setState(() => _biometric = v), Icons.fingerprint),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text("Account", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))]),
              child: Column(
                children: [
                  _buildActionTile("Edit Profile", "Change name, contact info", Icons.person_outline, () => {}),
                  const Divider(),
                  _buildActionTile("Change Password", "Update your access code", Icons.lock_outline, () => {}),
                  const Divider(),
                  _buildActionTile("Log Out", "Sign out of your account", Icons.logout, () async {
                    await AuthService().logout();
                    if (context.mounted) Navigator.pushAndRemoveUntil(context, FadeRoute(page: const LoginScreen()), (r) => false);
                  }, isDestructive: true),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Column(
                children: [
                  Text("Visual Pro CRM v2.1.0", style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Made for High Performance Teams", style: TextStyle(color: Colors.grey.shade300, fontSize: 12)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, Function(bool) onChanged, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: const Color(0xFF4E5AE8))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12))])),
          Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF4E5AE8))
        ],
      ),
    );
  }

  Widget _buildActionTile(String title, String subtitle, IconData icon, VoidCallback onTap, {bool isDestructive = false}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: isDestructive ? Colors.red.shade50 : Colors.grey.shade50, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: isDestructive ? Colors.red : const Color(0xFF4E5AE8))),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDestructive ? Colors.red : Colors.black87)), Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12))])),
            Icon(Icons.chevron_right, color: Colors.grey.shade300)
          ],
        ),
      ),
    );
  }
}

// --- SUB-SCREENS ---

void _showInputDialog(BuildContext context, String title, Function(String) onConfirm, {String? initialValue}) {
  TextEditingController controller = TextEditingController(text: initialValue);
  showDialog(context: context, builder: (context) => AlertDialog(title: Text(title), content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(hintText: "Enter value")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(onPressed: () { if (controller.text.isNotEmpty) { onConfirm(controller.text); Navigator.pop(context); }}, child: const Text("Save"))]));
}