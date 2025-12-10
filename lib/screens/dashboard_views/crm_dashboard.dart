import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class CRMDashboard extends StatelessWidget {
  final AppState state;
  const CRMDashboard({super.key, required this.state});

  @override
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

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlowingGradientCard(onTap: () => state.setView('doctors')),
          const SizedBox(height: 16), // Minimized Gap
          SizedBox(
            height: 140,
            child: Row(
              children: [
                Expanded(
                  child: CRMStatCard(
                      title: "Covered Doctors",
                      value: "${state.totalDoctors}",
                      subtitle: "Target Territory",
                      icon: Icons.person_pin_circle_outlined,
                      color: const Color(0xFF64B5F6)),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: CRMStatCard(
                      title: "Today's Plan",
                      value: "$todayCount Visits",
                      subtitle: "Scheduled",
                      icon: Icons.calendar_today,
                      color: const Color(0xFF81C784)),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: CRMStatCard(
                      title: "Inventory",
                      value: "${state.inventory.length}",
                      subtitle: "Items in Stock",
                      icon: Icons.inventory_2_outlined,
                      color: const Color(0xFFFFB74D)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16), // Minimized Gap
          Expanded(
            // Forces bottom section to fill remaining screen space
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Upcoming Visits Panel (Scrollable Internally)
                Expanded(
                  flex: 2,
                  child: FrostedGlassCard(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Upcoming Visits",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Color(0xFF1A1F36))),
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
                        const SizedBox(height: 16),
                        Expanded(
                          // ListView handles scrolling within the fixed card
                          child: displayVisits.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 20.0),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.event_available_rounded,
                                            size: 48,
                                            color: Colors.grey.shade300),
                                        const SizedBox(height: 12),
                                        Text("No upcoming visits scheduled.",
                                            style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontWeight: FontWeight.w500)),
                                        const SizedBox(height: 12),
                                        ElevatedButton(
                                            onPressed: () =>
                                                state.setView('schedule'),
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                foregroundColor:
                                                    const Color(0xFF5B58EB),
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 24,
                                                        vertical: 12),
                                                side: const BorderSide(
                                                    color: Color(0xFF5B58EB))),
                                            child: const Text("Plan Schedule"))
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount: displayVisits.length,
                                  itemBuilder: (context, index) {
                                    final appt = displayVisits[index];
                                    final timeStr =
                                        "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";
                                    return Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 12),
                                        child: _buildUpcomingCard(
                                            appt.doctorName,
                                            "${appt.date.day}/${appt.date.month} @ $timeStr • ${appt.notes}",
                                            const Color(0xFFE3F2FD),
                                            const Color(0xFF1976D2)));
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                // Quick Actions Panel (Fixed Fit)
                Expanded(
                  flex: 1,
                  child: FrostedGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Quick Actions",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Color(0xFF1A1F36))),
                        const SizedBox(height: 16),
                        _buildActionBtn(Icons.add, "Log New Visit",
                            onTap: () => state.setView('doctors')),
                        const SizedBox(height: 8),
                        _buildActionBtn(Icons.calendar_month, "Schedule Visit",
                            onTap: () => state.setView('schedule')),
                        const SizedBox(height: 8),
                        _buildActionBtn(Icons.inventory, "Check Inventory",
                            onTap: () => state.setView('inventory')),
                        const SizedBox(height: 8),
                        _buildActionBtn(
                            Icons.account_balance_wallet, "Add Expense",
                            onTap: () => state.setView('expenses')),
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
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ]),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.event_note, color: accent, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1A1F36))),
                const SizedBox(height: 4),
                Text(time,
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(6)),
            child: Text("Scheduled",
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.bold, color: accent)),
          )
        ],
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ]),
        child: Row(
          children: [
            Icon(icon, size: 22, color: const Color(0xFF5B58EB)),
            const SizedBox(width: 16),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Color(0xFF1A1F36))),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey.shade400)
          ],
        ),
      ),
    );
  }
}
