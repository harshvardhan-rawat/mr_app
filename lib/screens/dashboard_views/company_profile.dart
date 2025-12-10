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
        child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Using FrostedGlassCard instead of dark container
            FrostedGlassCard(
              width: 500,
              padding: const EdgeInsets.fromLTRB(40, 80, 40, 40),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Text(state.companyName,
                      style: const TextStyle(
                          fontSize: 32,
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
                  const SizedBox(height: 40),

                  // Inner Info Container
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade100),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 5))
                        ]),
                    child: Column(
                      children: [
                        _buildInfoRow(Icons.person_outline, "Representative",
                            state.userName),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child:
                                Divider(height: 1, color: Color(0xFFEEEEEE))),
                        _buildInfoRow(Icons.email_outlined, "Contact",
                            state.contactEmail),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child:
                                Divider(height: 1, color: Color(0xFFEEEEEE))),
                        _buildInfoRow(
                            Icons.phone_outlined, "Phone", state.contactPhone),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child:
                                Divider(height: 1, color: Color(0xFFEEEEEE))),
                        _buildInfoRow(Icons.location_on_outlined, "Region",
                            state.location),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child:
                                Divider(height: 1, color: Color(0xFFEEEEEE))),
                        _buildInfoRow(Icons.verified_user_outlined,
                            "License ID", "MR-2024-8859"),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Edit Button
                  ElevatedButton.icon(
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
                      label: const Text("Edit Company Details"))
                ],
              ),
            ),

            // Floating Logo
            Positioned(
              top: -60,
              child: Container(
                width: 120,
                height: 120,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF5B58EB).withOpacity(0.15),
                          blurRadius: 30,
                          offset: const Offset(0, 10))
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
          ],
        ),
      ]),
    ));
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
