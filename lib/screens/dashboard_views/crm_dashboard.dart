import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class CRMDashboard extends StatelessWidget {
  final AppState state;
  const CRMDashboard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final todayCount = state.appointments
        .where((a) =>
            a.date.year == now.year &&
            a.date.month == now.month &&
            a.date.day == now.day)
        .length;
    final displayVisits =
        state.appointments.where((a) => a.date.isAfter(startOfToday)).toList();

    // Reusable Cards
    final cardCoveredDoctors = CRMStatCard(
        title: "Covered Doctors",
        value: "${state.totalDoctors}",
        subtitle: "Target Territory",
        icon: Icons.person_pin_circle_outlined,
        gradientColors: const [Color(0xFF5C6BC0), Color(0xFF7986CB)]);

    final cardTodaysPlan = CRMStatCard(
        title: "Today's Plan",
        value: "$todayCount Visits",
        subtitle: "Scheduled",
        icon: Icons.calendar_today,
        gradientColors: const [Color(0xFF7E57C2), Color(0xFF9575CD)]);

    final cardInventory = CRMStatCard(
        title: "Inventory",
        value: "${state.inventory.length}",
        subtitle: "Items in Stock",
        icon: Icons.inventory_2_outlined,
        gradientColors: const [Color(0xFF42A5F5), Color(0xFF64B5F6)]);

    return LayoutBuilder(builder: (context, constraints) {
      // Dimensions for responsive compacting
      final h = constraints.maxHeight;
      final w = constraints.maxWidth;
      // If height is less than 750, we consider it "compact vertical"
      final isCompactHeight = h < 750;
      // If width is less than 1000, we consider it "compact horizontal" (smaller laptop/tablet)
      final isCompactWidth = w < 1000;

      // Dynamic sizing based on flags
      final double sectionGap = isCompactHeight ? 12.0 : 24.0;
      final double cardHeight = isCompactHeight ? 125.0 : 160.0;
      final double outerMargin = isCompactWidth ? 20.0 : 32.0;

      return Padding(
        padding: EdgeInsets.fromLTRB(outerMargin, 4, outerMargin, outerMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header (Adaptive Height via ConstrainedBox)
            StaggeredItem(
              index: 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: isCompactHeight
                        ? 180
                        : 220), // Reduce header max height on small screens
                child: _buildWelcomeHeader(state, compact: isCompactHeight),
              ),
            ),

            SizedBox(height: sectionGap),

            // 2. Stat Cards Row (Fixed Responsive Height)
            // 2. Stat Cards Row (Fixed Responsive Height)
            StaggeredItem(
              index: 1,
              child: SizedBox(
                height: cardHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment
                      .stretch, // Ensure cards fill the height defined by SizedBox
                  children: [
                    Expanded(child: cardCoveredDoctors),
                    SizedBox(width: sectionGap),
                    Expanded(child: cardTodaysPlan),
                    SizedBox(width: sectionGap),
                    Expanded(child: cardInventory),
                  ],
                ),
              ),
            ),

            SizedBox(height: sectionGap),

            // 3. Bottom Section (Fills remaining space)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Upcoming Visits (Takes more space: flex 12 vs 7)
                  // Upcoming Visits (Takes more space: flex 12 vs 7)
                  Expanded(
                    flex: 12,
                    child: StaggeredItem(
                      index: 2,
                      child: FrostedGlassCard(
                        padding: EdgeInsets.all(isCompactHeight ? 16 : 24),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("Upcoming Visits",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isCompactHeight ? 16 : 18,
                                        color: const Color(0xFF1A1F36))),
                                InkWell(
                                  onTap: () => state.setView('schedule'),
                                  child: const Text("View Calendar",
                                      style: TextStyle(
                                          color: Color(0xFF5B58EB),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                )
                              ],
                            ),
                            SizedBox(height: isCompactHeight ? 10 : 16),
                            Expanded(
                              child: displayVisits.isEmpty
                                  ? _buildEmptyState(state)
                                  : ListView.builder(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      itemCount: displayVisits.length,
                                      itemBuilder: (context, index) {
                                        final appt = displayVisits[index];
                                        // Build simpler date string for compact spaces if necessary
                                        final timeStr =
                                            "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";
                                        return Container(
                                            margin: const EdgeInsets.only(
                                                bottom: 10),
                                            child: _buildUpcomingCard(
                                                appt.doctorName,
                                                "${appt.date.day}/${appt.date.month} @ $timeStr • ${appt.notes}",
                                                const Color(0xFFE3F2FD),
                                                const Color(0xFF1976D2),
                                                () =>
                                                    state.setView('doctors')));
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: sectionGap),

                  // Weekly Performance Chart
                  Expanded(
                    flex: 7,
                    child: StaggeredItem(
                      index: 3,
                      child: FrostedGlassCard(
                        padding: EdgeInsets.all(isCompactHeight ? 16 : 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Slides Presented",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isCompactHeight ? 16 : 18,
                                        color: const Color(0xFF1A1F36))),
                                Text("Total slides shown in 7 days",
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12)),
                              ],
                            ),
                            SizedBox(height: isCompactHeight ? 10 : 16),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                    top: 16.0, right: 16.0, bottom: 8.0),
                                child: WeeklyActivityChart(state: state),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildEmptyState(AppState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_available_rounded,
              size: 40, color: Colors.grey.shade300),
          const SizedBox(height: 8),
          Text("No visits today.",
              style: TextStyle(
                  color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ElevatedButton(
              onPressed: () => state.setView('schedule'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF5B58EB),
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  side: const BorderSide(color: Color(0xFF5B58EB))),
              child: const Text("Plan"))
        ],
      ),
    );
  }

  Widget _buildUpcomingCard(
      String title, String time, Color bg, Color accent, VoidCallback? onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.blue.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.4))),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: bg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.event_note, color: accent, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF1A1F36))),
                          const SizedBox(height: 4),
                          Text(time,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 20, color: Colors.grey.shade400)
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader(AppState state, {bool compact = false}) {
    final hour = DateTime.now().hour;
    String greeting = "Good Morning";
    if (hour >= 12 && hour < 17) greeting = "Good Afternoon";
    if (hour >= 17) greeting = "Good Evening";

    // Compact styles
    final titleStyle = TextStyle(
        color: Colors.white,
        fontSize: compact ? 20 : 24,
        fontWeight: FontWeight.bold);

    // Hide logic for subtext if very compact (optional, but requested "compact")
    // Use ternary to show simpler text if compact

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 16 : 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
              colors: [Color(0xFF5B58EB), Color(0xFF8B88F7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF5B58EB).withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10))
          ]),
      child: Stack(
        children: [
          Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle),
              )),
          Positioned(
              left: -20,
              bottom: -20,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    shape: BoxShape.circle),
              )),
          Positioned(
              left: 40,
              top: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    shape: BoxShape.circle),
              )),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, // Hug content
            children: [
              Text("$greeting, ${state.userName}", style: titleStyle),
              SizedBox(height: compact ? 4 : 8),
              // If compact, hide the long description or truncate it
              if (!compact)
                Text(
                  "You have ${state.appointments.where((a) => a.date.day == DateTime.now().day).length} visits scheduled for today. Ready to crush your targets?",
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.9), fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              SizedBox(height: compact ? 8 : 20),
              ElevatedButton.icon(
                onPressed: () => state.setView('doctors'),
                icon: Icon(Icons.play_arrow_rounded,
                    color: const Color(0xFF5B58EB), size: compact ? 18 : 24),
                label: Text("Start E-Visual Aid",
                    style: TextStyle(
                        color: const Color(0xFF5B58EB),
                        fontWeight: FontWeight.bold,
                        fontSize: compact ? 13 : 14)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                        horizontal: compact ? 16 : 20,
                        vertical: compact ? 8 : 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
              )
            ],
          ),
        ],
      ),
    );
  }
}

class GlassQuickActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const GlassQuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  State<GlassQuickActionButton> createState() => _GlassQuickActionButtonState();
}

class _GlassQuickActionButtonState extends State<GlassQuickActionButton> {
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
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transform: Matrix4.identity()..scale(_isPressed ? 0.98 : 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5B58EB)
                    .withOpacity(_isHovered ? 0.2 : (_isPressed ? 0.1 : 0.05)),
                blurRadius: _isHovered ? 15 : 10,
                offset: _isPressed ? const Offset(0, 2) : const Offset(0, 4),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.6), width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(widget.icon, size: 22, color: const Color(0xFF5B58EB)),
                    const SizedBox(width: 16),
                    Text(widget.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1F36))),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios_rounded,
                        size: 14, color: Colors.grey.shade400)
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

class WeeklyActivityChart extends StatelessWidget {
  final AppState state;
  const WeeklyActivityChart({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final Map<int, int> counts = {};
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      counts[i] = 0;
    }

    for (var r in state.reports) {
      final diff = now.difference(r.date).inDays;
      if (diff >= 0 && diff < 7) {
        int graphIndex = 6 - diff;
        // Simulate slides count based on duration (approx 45s per slide)
        int slides = (r.durationSeconds / 45).ceil().clamp(1, 15);
        counts[graphIndex] = (counts[graphIndex] ?? 0) + slides;
      }
    }

    final barGroups = List.generate(7, (i) {
      return BarChartGroupData(x: i, barRods: [
        BarChartRodData(
            toY: counts[i]!.toDouble(),
            gradient: const LinearGradient(
              colors: [Color(0xFF8B88F7), Color(0xFF5B58EB)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            width: 16,
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: (counts.values.reduce((a, b) => a > b ? a : b) + 5)
                  .toDouble(),
              color: const Color(0xFF5B58EB).withOpacity(0.05),
            ),
            borderRadius: BorderRadius.circular(8))
      ]);
    });

    // Calculate dynamic MaxY rounded up to nearest 5
    double maxVal = counts.values.reduce((a, b) => a > b ? a : b).toDouble();
    double maxY = ((maxVal + 5) / 5).ceil() * 5.0;

    return BarChart(
      BarChartData(
        barGroups: barGroups,
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            // tooltipBgColor: Colors.blueGrey,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                "${rod.toY.toInt()} Slides",
                const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final int index = value.toInt();
                final date = now.subtract(Duration(days: 6 - index));

                String text;
                if (index == 6) {
                  text = "Today";
                } else {
                  text = DateFormat('E').format(date);
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    text,
                    style: TextStyle(
                        color: index == 6
                            ? const Color(0xFF5B58EB)
                            : Colors.grey.shade400,
                        fontSize: 10,
                        fontWeight:
                            index == 6 ? FontWeight.bold : FontWeight.w500),
                  ),
                );
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 5,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const SizedBox();
                // Avoid printing label if it's too close to MaxY (top edge)
                if (value > maxY - 2) return const SizedBox();

                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.grey.withOpacity(0.1),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }
}
