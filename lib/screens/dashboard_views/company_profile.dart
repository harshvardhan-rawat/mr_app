import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../utils.dart';
import '../../widgets/common_widgets.dart';

class CompanyProfileView extends StatelessWidget {
  final AppState state;
  final Function(BuildContext, AppState) onEditProfile;

  const CompanyProfileView(
      {super.key, required this.state, required this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Using FrostedGlassCard instead of dark container
          FrostedGlassCard(
            width: 500,
            padding: const EdgeInsets.fromLTRB(32, 60, 32, 24),
            child: Column(
              children: [
                const SizedBox(height: 10),
                const SizedBox(height: 20),
                StaggeredItem(
                  index: 1,
                  child: Column(
                    children: [
                      Text(state.companyName,
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1F36), // Dark Navy
                              letterSpacing: -0.5)),
                      const SizedBox(height: 8),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFF5B58EB).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20)),
                          child: const Text("Medical Representative Portal",
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF5B58EB),
                                  fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Inner Info Container
                StaggeredItem(
                  index: 2,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(24),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.6)),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF5B58EB).withOpacity(0.04),
                              blurRadius: 20,
                              offset: const Offset(0, 4))
                        ]),
                    child: Column(
                      children: [
                        _buildInfoRow(Icons.person_outline, "Representative",
                            state.userName),
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                                height: 1,
                                color: Colors.blue.withOpacity(0.08))),
                        _buildInfoRow(Icons.email_outlined, "Contact",
                            state.contactEmail),
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                                height: 1,
                                color: Colors.blue.withOpacity(0.08))),
                        _buildInfoRow(
                            Icons.phone_outlined, "Phone", state.contactPhone),
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                                height: 1,
                                color: Colors.blue.withOpacity(0.08))),
                        _buildInfoRow(Icons.location_on_outlined, "Region",
                            state.location),
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                                height: 1,
                                color: Colors.blue.withOpacity(0.08))),
                        _buildInfoRow(Icons.verified_user_outlined,
                            "License ID", "MR-2024-8859"),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Edit Button
                StaggeredItem(
                  index: 3,
                  child: ElevatedButton.icon(
                      onPressed: () => onEditProfile(context, state),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF5B58EB),
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: const BorderSide(color: Color(0xFF5B58EB)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12)),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text("Edit Company Details")),
                )
              ],
            ),
          ),

          // Floating Logo
          Positioned(
            top: -60,
            child: StaggeredItem(
              index: 0,
              child: Container(
                width: 120,
                height: 120,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF5B58EB).withOpacity(0.2),
                          blurRadius: 30,
                          offset: const Offset(0, 15))
                    ]),
                child: ClipOval(
                  child: state.companyLogoPath != null
                      ? getUniversalImage(state.companyLogoPath!,
                          fit: BoxFit.cover)
                      : Container(
                          decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFE3F2FD),
                                    Color(0xFFF3E5F5)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight),
                              borderRadius: BorderRadius.circular(60)),
                          child: const Icon(Icons.business_rounded,
                              size: 50, color: Color(0xFF5B58EB))),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: const Color(0xFF5B58EB).withOpacity(0.05),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: const Color(0xFF5B58EB), size: 18),
        ),
        const SizedBox(width: 16),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 13,
                    fontWeight: FontWeight.w600))),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1F36), // Dark Navy
                fontSize: 14)),
      ],
    );
  }
}
