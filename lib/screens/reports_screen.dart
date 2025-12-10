import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    List<int> chartData = List.filled(7, 0);
    for (var r in state.reports) {
      int dayDiff = DateTime.now().difference(r.date).inDays;
      if (dayDiff < 7) chartData[6 - dayDiff]++;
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
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF1A1F36).withOpacity(0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 10))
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
                            Text("Weekly Engagement",
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0)),
                            const SizedBox(height: 4),
                            Text("${state.reports.length} Visits",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 24,
                                    color: Color(0xFF1A1F36))),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(20)),
                          child: const Row(
                            children: [
                              Icon(Icons.trending_up,
                                  size: 16, color: Color(0xFF2E7D32)),
                              SizedBox(width: 4),
                              Text("+12%",
                                  style: TextStyle(
                                      color: Color(0xFF2E7D32),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                        height: 320, child: SimpleBarChart(values: chartData)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            const StaggeredItem(
                index: 1,
                child: Text("Recent History",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1F36)))),
            const SizedBox(height: 16),
            state.reports.isEmpty
                ? StaggeredItem(
                    index: 2,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        children: [
                          PulseIcon(
                              icon: Icons.history_toggle_off,
                              size: 48,
                              color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text("No recent activity",
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontWeight: FontWeight.w600)),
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
                      final durationText =
                          mins > 0 ? "${mins}m ${secs}s" : "${secs}s";

                      return StaggeredItem(
                        index: index + 2,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade100),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.01),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4))
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFF0F4FF),
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Icon(Icons.person_rounded,
                                    color: Color(0xFF4E5AE8), size: 20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(report.doctorName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: Color(0xFF1A1F36))),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.folder_open,
                                            size: 12,
                                            color: Colors.grey.shade500),
                                        const SizedBox(width: 4),
                                        Text(report.visualAidName,
                                            style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(6)),
                                    child: Text(durationText,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1A1F36))),
                                  ),
                                  const SizedBox(height: 8),
                                  if (report.latitude != null)
                                    InkWell(
                                      onTap: () {
                                        launchUrl(
                                            Uri.parse(
                                                "https://www.google.com/maps/search/?api=1&query=${report.latitude},${report.longitude}"),
                                            mode:
                                                LaunchMode.externalApplication);
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.location_on,
                                              size: 12,
                                              color: Color(0xFF4E5AE8)),
                                          const SizedBox(width: 2),
                                          const Text("Map",
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Color(0xFF4E5AE8),
                                                  fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    )
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    }),
          ],
        ),
      ),
    );
  }
}
