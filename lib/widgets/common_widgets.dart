import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils.dart';

// --- FADE ROUTE ANIMATION ---
class FadeRoute extends PageRouteBuilder {
  final Widget page;
  FadeRoute({required this.page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            var curve = Curves.easeOutQuint;
            var fadeAnimation = Tween(begin: 0.0, end: 1.0)
                .animate(CurvedAnimation(parent: animation, curve: curve));
            var scaleAnimation = Tween(begin: 0.98, end: 1.0)
                .animate(CurvedAnimation(parent: animation, curve: curve));
            return FadeTransition(
              opacity: fadeAnimation,
              child: ScaleTransition(scale: scaleAnimation, child: child),
            );
          },
          transitionDuration: const Duration(milliseconds: 600),
        );
}

// --- NEW: GLOWING GRADIENT CARD WITH MOVING STROKE (VISUAL AID CTA) ---
class GlowingGradientCard extends StatefulWidget {
  final VoidCallback onTap;
  const GlowingGradientCard({super.key, required this.onTap});
  @override
  State<GlowingGradientCard> createState() => _GlowingGradientCardState();
}

class _GlowingGradientCardState extends State<GlowingGradientCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            // Stack: Glass Body + Gradient Border Painter
            return Stack(
              children: [
                // 1. The Glass Body (Transparent)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(
                          color: Colors.white
                              .withOpacity(0.6), // Transparent Glass
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                                color: const Color(0xFF5B58EB).withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10))
                          ]),
                      child: Row(
                        children: [
                          const SizedBox(width: 24),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFF5B58EB)
                                          .withOpacity(0.2),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4))
                                ]),
                            child: ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(colors: [
                                      Color(0xFF00C6FF),
                                      Color(0xFF5B58EB)
                                    ]).createShader(bounds),
                                child: const Icon(Icons.play_arrow_rounded,
                                    size: 32, color: Colors.white)),
                          ),
                          const SizedBox(width: 20),
                          const Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Start E-Visual Aid",
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 20,
                                        color: Color(0xFF1A1F36))), // Dark Text
                                SizedBox(height: 4),
                                Text(
                                    "Showcase visual aids to doctors seamlessly.",
                                    style: TextStyle(
                                        color: Color(0xFF607D8B), // Blue Grey
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. The Moving Gradient Border
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GradientBorderPainter(
                        progress: _controller.value, width: 3.0, radius: 20.0),
                  ),
                ),
              ],
            );
          }),
    );
  }
}

class _GradientBorderPainter extends CustomPainter {
  final double progress;
  final double width;
  final double radius;

  _GradientBorderPainter(
      {required this.progress, required this.width, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: pi * 2,
        colors: const [
          Color(0xFFFF00CC), // Magenta
          Color(0xFF333399), // Deep Purple
          Color(0xFF00C6FF), // Cyan
          Color(0xFFFFFF00), // Yellow
          Color(0xFFFF00CC), // Loop
        ],
        transform: GradientRotation(progress * 2 * pi),
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientBorderPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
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
    final rect =
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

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
        canvas.drawArc(
            rect, startAngle + 0.05, sweepAngle - 0.05, false, paint);
      } else {
        canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      }
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// --- BACKGROUND MESH GRADIENT (VIBRANT AERO THEME) ---
class MeshGradientBackground extends StatelessWidget {
  const MeshGradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Color(0xFFF0F4F8),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE3F2FD), // Light Blue
                Color(0xFFEDE7F6), // Deep Lavender
                Color(0xFFE0F7FA), // Cyan Tint
              ])),
      child: Stack(
        children: [
          // 1. Primary Vibrant Blob (Blue-Purple)
          Positioned(
              top: -150,
              left: -100,
              child: _buildOrb(const Color(0xFF5B58EB).withOpacity(0.35))),

          // 2. Secondary Vibrant Blob (Cyan-Teal)
          Positioned(
              bottom: -200,
              right: -100,
              child: _buildOrb(const Color(0xFF00BFA5).withOpacity(0.25))),

          // 3. Highlight Blob (Pink/Orange) - Adds warmth
          Positioned(
              top: 200,
              right: 50,
              child: _buildOrb(const Color(0xFFFF4081).withOpacity(0.15))),

          // 4. Deep Depth Blob (Royal Blue)
          Positioned(
              bottom: 100,
              left: -50,
              child: _buildOrb(const Color(0xFF2979FF).withOpacity(0.15))),

          // Glass Blur Overlay
          BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(color: Colors.white.withOpacity(0.1))),
        ],
      ),
    );
  }

  Widget _buildOrb(Color color) {
    return Container(
      width: 500,
      height: 500,
      decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(blurRadius: 120, color: color, spreadRadius: 20)
          ]),
    );
  }
}

// --- FROSTED GLASS CARD (VIBRANT DEPTH) ---
class FrostedGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  const FrostedGlassCard(
      {super.key,
      required this.child,
      this.padding,
      this.width,
      this.height,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            width: width,
            height: height,
            padding: padding ?? const EdgeInsets.all(24),
            decoration: BoxDecoration(
                // Gradient adds depth so it's not just flat white
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.8),
                      Colors.white.withOpacity(0.5),
                    ]),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: Colors.white.withOpacity(0.6), width: 1.5),
                boxShadow: [
                  // Multi-layered shadow for 3D pop
                  BoxShadow(
                    color: const Color(0xFF5B58EB)
                        .withOpacity(0.08), // Colored shadow
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                  BoxShadow(
                      color: Colors.white.withOpacity(0.5),
                      blurRadius: 0,
                      offset: const Offset(0, 0), // Inner rim light simulation
                      spreadRadius: 1)
                ]),
            child: child,
          ),
        ),
      ),
    );
  }
}

// --- PULSE ICON ---
class PulseIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;
  const PulseIcon(
      {super.key, required this.icon, required this.color, required this.size});
  @override
  State<PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<PulseIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.15)
            .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: Icon(widget.icon, color: widget.color, size: widget.size));
  }
}

// --- GLASS USER BADGE ---
class GlassUserBadge extends StatelessWidget {
  final String name;
  final String? imagePath;
  final VoidCallback? onTap;
  const GlassUserBadge(
      {super.key, required this.name, this.imagePath, this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white.withOpacity(0.8),
                  backgroundImage: imagePath != null
                      ? getUniversalImageProvider(imagePath!) // Requires utils
                      : null,
                  child: imagePath == null
                      ? const Icon(Icons.person, color: Colors.grey, size: 18)
                      : null,
                ),
                const SizedBox(width: 10),
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF1A1F36))),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    size: 16, color: Color(0xFF1A1F36))
              ],
            ),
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
  @override
  State<AnimatedSearchField> createState() => _AnimatedSearchFieldState();
}

class _AnimatedSearchFieldState extends State<AnimatedSearchField> {
  final FocusNode _focus = FocusNode();
  bool _hasFocus = false;
  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _hasFocus = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          height: 45,
          transform: Matrix4.identity()..scale(_hasFocus ? 1.01 : 1.0),
          decoration: BoxDecoration(
              color: _hasFocus ? Colors.white : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              boxShadow: _hasFocus
                  ? [
                      BoxShadow(
                          color: const Color(0xFF4E5AE8).withOpacity(0.4),
                          blurRadius: 12,
                          spreadRadius: 1)
                    ]
                  : [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4))
                    ],
              border: Border.all(
                  color: _hasFocus
                      ? Colors.white.withOpacity(0.5)
                      : Colors.white.withOpacity(0.3),
                  width: 1.5)),
          child: Row(children: [
            Icon(Icons.search_rounded,
                color:
                    _hasFocus ? const Color(0xFF4E5AE8) : Colors.grey.shade600),
            const SizedBox(width: 12),
            Expanded(
                child: TextField(
                    focusNode: _focus,
                    onChanged: widget.onChanged,
                    decoration: InputDecoration(
                        hintText: "Search for Doctor...",
                        border: InputBorder.none,
                        hintStyle: TextStyle(color: Colors.grey.shade600))))
          ]),
        ),
      ),
    );
  }
}

// --- STAGGERED ANIMATION ---
class StaggeredItem extends StatefulWidget {
  final int index;
  final Widget child;
  const StaggeredItem({super.key, required this.index, required this.child});
  @override
  State<StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<StaggeredItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offset;
  late Animation<double> _fade;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this);
    _offset = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutQuint));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    Future.delayed(Duration(milliseconds: widget.index * 50), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
        opacity: _fade,
        child: SlideTransition(position: _offset, child: widget.child));
  }
}

// --- HOVER CARD ---
class HoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const HoverCard({super.key, required this.child, this.onTap});
  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _isHovered = false;
  @override
  Widget build(BuildContext context) {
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
              boxShadow: [
                BoxShadow(
                    color: _isHovered
                        ? const Color(0xFF4E5AE8).withOpacity(0.15)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: _isHovered ? 25 : 15,
                    offset: const Offset(0, 8),
                    spreadRadius: -2)
              ]),
          child: widget.child,
        ),
      ),
    );
  }
}

// --- CRM STAT CARD (ORGANIC GLASS STYLE) ---
class CRMStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  const CRMStatCard(
      {super.key,
      required this.title,
      required this.value,
      required this.subtitle,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12), // Reduced padding
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10))
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center, // Changed to center
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6), // Reduced padding
                decoration: BoxDecoration(
                    color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18), // Reduced size
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12, // Reduced font
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8), // Reduced spacing
          Text(value,
              style: const TextStyle(
                  color: Color(0xFF1A1F36),
                  fontSize: 24, // Reduced font
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 2), // Reduced padding
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20)),
            child: Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)), // Reduced font
          )
        ],
      ),
    );
  }
}

// --- DOCTOR SUMMARY CARD ---
class DoctorSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  const DoctorSummaryCard(
      {super.key,
      required this.title,
      required this.value,
      required this.subtitle,
      required this.icon,
      required this.gradientColors});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                  color: gradientColors.last.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ]),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: gradientColors.first.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: gradientColors.last, size: 18))
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value,
                    style: const TextStyle(
                        color: Color(0xFF1A1F36),
                        fontSize: 26,
                        fontWeight: FontWeight.w800)),
                Text(title,
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                        fontWeight: FontWeight.w600))
              ])
            ]),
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
    if (maxVal == 0) maxVal = 1;

    final today = DateTime.now();
    final List<String> weekDays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun'
    ];
    final List<String> labels = List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      return weekDays[date.weekday - 1];
    });

    return Container(
      height: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Activity Trend",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Color(0xFF1A1F36))),
              Icon(Icons.show_chart_rounded, color: Colors.grey.shade400)
            ],
          ),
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
                            width: 32, // Wider bars
                            height: 120,
                            decoration: BoxDecoration(
                              color: const Color(
                                  0xFFF7F9FC), // Very light grey track
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          // ANIMATED BAR GROWTH
                          TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: targetHeight),
                              duration: Duration(
                                  milliseconds: 1200 +
                                      (index * 100)), // Staggered duration
                              curve: Curves.elasticOut, // BOUNCY EFFECT
                              builder: (context, height, child) {
                                return Container(
                                  width: 32,
                                  height: height,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isToday
                                          ? [
                                              const Color(0xFF5B58EB),
                                              const Color(0xFF9089F0)
                                            ]
                                          : [
                                              const Color(0xFFE0E6ED),
                                              const Color(0xFFE8EEF5)
                                            ],
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                );
                              }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(labels[index],
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isToday
                                ? const Color(0xFF5B58EB)
                                : Colors.grey.shade400)),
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
  @override
  State<AnimatedGradientBox> createState() => _AnimatedGradientBoxState();
}

class _AnimatedGradientBoxState extends State<AnimatedGradientBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Alignment> _top;
  late Animation<Alignment> _bottom;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 10))
          ..repeat();
    _top = TweenSequence<Alignment>([
      TweenSequenceItem(
          tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft),
          weight: 1)
    ]).animate(_controller);
    _bottom = TweenSequence<Alignment>([
      TweenSequenceItem(
          tween: Tween(begin: Alignment.bottomRight, end: Alignment.bottomLeft),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.bottomLeft, end: Alignment.topLeft),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.topLeft, end: Alignment.topRight),
          weight: 1),
      TweenSequenceItem(
          tween: Tween(begin: Alignment.topRight, end: Alignment.bottomRight),
          weight: 1)
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
            gradient: LinearGradient(colors: const [
          Color(0xFF3F51B5),
          Color(0xFF9C27B0),
          Color(0xFF00BCD4)
        ], begin: _top.value, end: _bottom.value)),
        child: Stack(
          children: [
            Align(
                alignment: Alignment.topLeft,
                child: Icon(Icons.auto_awesome,
                    color: Colors.white.withOpacity(0.8), size: 60)),
            Align(
              alignment: Alignment.bottomLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StaggeredItem(
                      index: 0,
                      child: Text("Visual Pro",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.bold))),
                  const SizedBox(height: 16),
                  StaggeredItem(
                      index: 1,
                      child: Text("Your personal hub for seamless detailing.",
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 18,
                              height: 1.5))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
