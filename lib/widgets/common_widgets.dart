import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils.dart';
export 'gradient_fab.dart';

// --- FADE ROUTE ANIMATION (OPTIMIZED) ---
// OPTIMIZED: Faster transition (300ms instead of 600ms), simpler animation
class FadeRoute extends PageRouteBuilder {
  final Widget page;
  FadeRoute({required this.page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            // OPTIMIZED: Simple fade only, faster
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 300),
        );
}

// --- GLOWING GRADIENT CARD (OPTIMIZED) ---
// Performance-optimized: No blur, still has attractive gradient border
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
    // Keep gradient animation as it's lightweight (just a custom painter)
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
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
            return Stack(
              children: [
                // OPTIMIZED: Removed BackdropFilter, using solid white background
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color:
                                const Color(0xFF5B58EB).withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 6))
                      ]),
                  child: Row(
                    children: [
                      const SizedBox(width: 24),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF5B58EB), Color(0xFF00C6FF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: const Color(0xFF5B58EB)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3))
                            ]),
                        child: const Icon(Icons.play_arrow_rounded,
                            size: 32, color: Colors.white),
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
                                    color: Color(0xFF1A1F36))),
                            SizedBox(height: 4),
                            Text("Showcase visual aids to doctors seamlessly.",
                                style: TextStyle(
                                    color: Color(0xFF607D8B),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),

                // Keep the gradient border animation (it's lightweight)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GradientBorderPainter(
                        progress: _controller.value, width: 2.5, radius: 20.0),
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
  final double width;
  final bool hasGlow;

  DonutChartPainter(
      {required this.values,
      required this.colors,
      this.width = 0,
      this.hasGlow = false});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width / 2, size.height / 2);
    final strokeWidth = width > 0 ? width : radius * 0.4;
    final rect =
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    double startAngle = -pi / 2;
    double total = values.fold(0.0, (sum, item) => sum + item);

    if (total == 0) return;

    // Draw Glow (Back layer)
    if (hasGlow) {
      double glowStartAngle = startAngle;
      for (int i = 0; i < values.length; i++) {
        final sweepAngle = (values[i] / total) * 2 * pi;
        final paint = Paint()
          ..color = colors[i].withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 4
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

        if (sweepAngle > 0.1) {
          canvas.drawArc(
              rect, glowStartAngle + 0.05, sweepAngle - 0.05, false, paint);
        } else {
          canvas.drawArc(rect, glowStartAngle, sweepAngle, false, paint);
        }
        glowStartAngle += sweepAngle;
      }
    }

    // Draw Main Arcs (Front layer)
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

// --- NEW: MINI BAR CHART PAINTER ---
class MiniBarChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  MiniBarChartPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    double maxVal = values.reduce(max);
    if (maxVal == 0) maxVal = 1;

    final barWidth = size.width / (values.length * 2 - 1);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < values.length; i++) {
      paint.color = colors[i];
      final height = (values[i] / maxVal) * size.height;
      final left = i * barWidth * 2;
      final top = size.height - height;

      // Draw Bar
      final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barWidth, height),
          Radius.circular(barWidth / 2));
      canvas.drawRRect(rrect, paint);

      // Draw Glow
      final glowPaint = Paint()
        ..color = colors[i].withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawRRect(rrect, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// --- BACKGROUND GRADIENT (OPTIMIZED) ---
// Performance-optimized: Static gradient, no animations, no blur
class MeshGradientBackground extends StatelessWidget {
  const MeshGradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF5F3FF), // Light lavender
                Color(0xFFEEF2FF), // Soft indigo
                Color(0xFFEFF6FF), // Light blue
              ],
            ),
          ),
        ),
        // Subtle animated mesh-like circles for "state of the art" feel
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF5B58EB).withValues(alpha: 0.1),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -50,
          left: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF00C6FF).withValues(alpha: 0.1),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// --- FROSTED CARD (CROSS-PLATFORM OPTIMIZED) ---
// Enhanced for consistent floating appearance on Windows and Android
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
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          // Multi-layer shadows for floating effect on all platforms
          boxShadow: [
            // Primary shadow - creates depth
            BoxShadow(
              color: const Color(0xFF1A237E).withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 12),
              spreadRadius: 0,
            ),
            // Secondary shadow - softer ambient
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              padding: padding ?? const EdgeInsets.all(24),
              decoration: BoxDecoration(
                // Slightly more opaque for better visibility on Windows
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 1.5,
                ),
                // Inner gradient for glass sheen effect
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.95),
                    Colors.white.withValues(alpha: 0.80),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// --- PULSE ICON (OPTIMIZED) ---
// OPTIMIZED: Static icon instead of continuously animating
class PulseIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const PulseIcon(
      {super.key, required this.icon, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    // OPTIMIZED: No animation - just show the icon
    return Icon(icon, color: color, size: size);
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
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white.withValues(alpha: 0.8),
                  backgroundImage: imagePath != null
                      ? getUniversalImageProvider(imagePath!,
                          width: 100, height: 100) // Optimize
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
    // OPTIMIZED: Removed BackdropFilter for performance
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 45,
      decoration: BoxDecoration(
          color: _hasFocus ? Colors.white : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: _hasFocus
              ? [
                  BoxShadow(
                      color: const Color(0xFF4E5AE8).withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 0)
                ]
              : [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ],
          border: Border.all(
              color: _hasFocus
                  ? const Color(0xFF4E5AE8).withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.2),
              width: 1)),
      child: Row(children: [
        Icon(Icons.search_rounded,
            color: _hasFocus ? const Color(0xFF4E5AE8) : Colors.grey.shade600),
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
    );
  }
}

// --- STAGGERED ANIMATION (OPTIMIZED) ---
// Fast, lightweight staggered animation for smooth UI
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
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    // PREMIUM: 600ms duration with a smooth backOut curve for an elegant settle
    _controller = AnimationController(
        duration: const Duration(milliseconds: 600), vsync: this);
    _fade = CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOutBack));

    // PREMIUM: 50ms stagger creates a visible "wave" effect, capped to avoid long waits
    final int delay = (widget.index * 50).clamp(0, 500);
    Future.delayed(Duration(milliseconds: delay), () {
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
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15), // Subtle upward slide
          end: Offset.zero,
        ).animate(_fade),
        child: widget.child,
      ),
    );
  }
}

// --- HOVER CARD ---
class HoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const HoverCard(
      {super.key, required this.child, this.onTap, this.onLongPress});
  @override
  State<HoverCard> createState() => _HoverCardState();
}

// OPTIMIZED: Simplified HoverCard - no animation for better scroll performance
class _HoverCardState extends State<HoverCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child:
          widget.child, // Just pass through the child - no animation overhead
    );
  }
}

// --- CRM STAT CARD (COLORFUL GRADIENT STYLE) ---
class CRMStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;

  const CRMStatCard(
      {super.key,
      required this.title,
      required this.value,
      required this.subtitle,
      required this.icon,
      required this.gradientColors});

  @override
  Widget build(BuildContext context) {
    // Parse value to int for animation if possible
    int? numericValue = int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));

    return LayoutBuilder(builder: (context, constraints) {
      final double h = constraints.maxHeight;
      // Check if we are in a constrained height environment
      final bool isTight = h < 145 && h.isFinite;

      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors),
            boxShadow: [
              BoxShadow(
                  color: gradientColors.last.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 8))
            ]),
        child: Stack(
          children: [
            // Decorative Overlay Shape (The "Elegance" Curve)
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(50),
                    topLeft: Radius.circular(50),
                    bottomRight: Radius.circular(50),
                  ),
                ),
              ),
            ),
            Positioned(
              left: -20,
              bottom: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Content
            Padding(
              padding: EdgeInsets.all(isTight ? 12 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle),
                        child: Icon(icon, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  // Use Flexible to allow value to shrink if absolutely necessary, or just fit
                  numericValue != null
                      ? TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: numericValue),
                          duration: const Duration(milliseconds: 1500),
                          curve: Curves.easeOutExpo,
                          builder: (context, val, child) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                                "$val${value.replaceAll(RegExp(r'[0-9]'), '')}",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5)),
                          ),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(value,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5)),
                        ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  )
                ],
              ),
            ),
          ],
        ),
      );
    });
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
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                  color: gradientColors.last.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ]),
        child: Stack(
          children: [
            Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                      color: gradientColors.last.withValues(alpha: 0.05),
                      shape: BoxShape.circle),
                )),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: gradientColors.first
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(icon,
                                  color: gradientColors.last, size: 18))
                        ]),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
          ],
        ),
      ),
    );
  }
}

// --- SIMPLE BAR CHART ---
class SimpleBarChart extends StatefulWidget {
  final List<int> values;
  const SimpleBarChart({super.key, required this.values});

  @override
  State<SimpleBarChart> createState() => _SimpleBarChartState();
}

class _SimpleBarChartState extends State<SimpleBarChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.values.isEmpty) return const SizedBox();
    int maxVal = widget.values.reduce(max);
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
    // Reverse logic if data is [Mon, Tue... Today] or [Today-6, Today-5... Today]
    // Assuming values are [Day-6, ..., Today]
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
              color: Colors.black.withValues(alpha: 0.02),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Activity Trend",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Color(0xFF1A1F36))),
                  const SizedBox(height: 4),
                  Text("Last 7 Days Performance",
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500)),
                ],
              ),
              Icon(Icons.bar_chart_rounded, color: Colors.grey.shade300)
            ],
          ),
          const SizedBox(height: 30), // More space for floating tooltips
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(widget.values.length, (index) {
                final v = widget.values[index];
                final isToday = index == 6;
                final isTouched = _touchedIndex == index;
                final targetHeight = (v / maxVal) * 120;

                return GestureDetector(
                  onTapDown: (_) => setState(() => _touchedIndex = index),
                  onTapUp: (_) => setState(() => _touchedIndex = null),
                  onTapCancel: () => setState(() => _touchedIndex = null),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Floating Tooltip Bubble
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: isTouched ? 1.0 : 0.0,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: const Color(0xFF1A1F36),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4))
                              ]),
                          child: Text(
                            "$v",
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        ),
                      ),
                      // The Bar
                      Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            width: 32,
                            height: 120,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F9FC),
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: targetHeight),
                              duration:
                                  Duration(milliseconds: 1200 + (index * 100)),
                              curve: Curves.elasticOut,
                              builder: (context, height, child) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 32,
                                  height: height,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isTouched
                                          ? [
                                              const Color(0xFF42A5F5),
                                              const Color(0xFF64B5F6)
                                            ] // Highlight color
                                          : (isToday
                                              ? [
                                                  const Color(0xFF5B58EB),
                                                  const Color(0xFF9089F0)
                                                ]
                                              : [
                                                  const Color(0xFFE0E6ED),
                                                  const Color(0xFFE8EEF5)
                                                ]),
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: isTouched
                                        ? [
                                            BoxShadow(
                                                color: const Color(0xFF42A5F5)
                                                    .withValues(alpha: 0.4),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4))
                                          ]
                                        : [],
                                  ),
                                );
                              }),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(labels[index],
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isToday || isTouched
                                  ? const Color(0xFF5B58EB)
                                  : Colors.grey.shade400)),
                    ],
                  ),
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
  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 15))
          ..repeat();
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: const [
              Color(0xFF3F51B5),
              Color(0xFF9C27B0),
              Color(0xFF00BCD4),
            ],
            // Smooth circular rotation using inline calculation
            begin: Alignment(cos(_controller.value * 2 * pi),
                sin(_controller.value * 2 * pi)),
            end: Alignment(cos(_controller.value * 2 * pi + pi),
                sin(_controller.value * 2 * pi + pi)),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              reverse: true, // Focus on bottom (Text) if overflowing
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.auto_awesome,
                          color: Colors.white.withValues(alpha: 0.8), size: 60),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          StaggeredItem(
                              index: 0,
                              child: Text("Your Fieldwork, Simplified.",
                                  maxLines: 2, // Allow 2 lines
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 32,
                                      height: 1.2,
                                      fontWeight: FontWeight.bold))),
                          const SizedBox(height: 8),
                          StaggeredItem(
                              index: 1,
                              child: Text(
                                  "Empower your field visits with AI insights, seamless detailing, and real-time analytics.",
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 13,
                                      height: 1.4))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- GLASS ACTION BUTTON (PREMIUM BLURRY STYLE) ---
class GlassActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color?
      color; // Optional override color for icon/text (defaults to white)
  final bool isSubtle; // For smaller, subtle buttons

  const GlassActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.isSubtle = false,
  });

  @override
  State<GlassActionButton> createState() => _GlassActionButtonState();
}

class _GlassActionButtonState extends State<GlassActionButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transform: Matrix4.identity()..scale(_isPressed ? 0.96 : 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              // Shadow Logic:
              // User said "shadow is going too down".
              // Idle: Tight shadow (offset 0, 4).
              // Hover: Slightly blurrier but SAME offset (don't move down).
              // Pressed: Very tight (offset 0, 2).
              BoxShadow(
                color: (widget.color ?? const Color(0xFF5B58EB)).withValues(
                    alpha: _isHovered ? 0.25 : (_isPressed ? 0.1 : 0.15)),
                blurRadius: _isHovered ? 20 : 10,
                offset: _isPressed ? const Offset(0, 1.5) : const Offset(0, 2),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: widget.isSubtle
                    ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
                    : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2), // The Glass tint
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon,
                        color: widget.color ?? Colors.white,
                        size: widget.isSubtle ? 18 : 22),
                    const SizedBox(width: 12),
                    Text(
                      widget.label,
                      style: TextStyle(
                          color: widget.color ?? Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: widget.isSubtle ? 13 : 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- SCALE TAP ANIMATION ---
class ScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final Duration duration;
  final double scaleMin;
  const ScaleTap({
    super.key,
    required this.child,
    required this.onPressed,
    this.duration = const Duration(milliseconds: 100),
    this.scaleMin = 0.95,
  });

  @override
  State<ScaleTap> createState() => _ScaleTapState();
}

class _ScaleTapState extends State<ScaleTap>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scale = Tween<double>(begin: 1.0, end: widget.scaleMin)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onPressed();
  }

  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

// --- SKELETON LOADER ---
class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  const SkeletonLoader(
      {super.key,
      required this.width,
      required this.height,
      this.borderRadius = 8});

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat();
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
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                  colors: [
                    Colors.grey.shade200,
                    Colors.grey.shade100,
                    Colors.grey.shade200
                  ],
                  stops: const [
                    0.1,
                    0.5,
                    0.9
                  ],
                  begin: Alignment(-1.0 + (_controller.value * 2), 0),
                  end: Alignment(1.0 + (_controller.value * 2), 0))),
        );
      },
    );
  }
}
