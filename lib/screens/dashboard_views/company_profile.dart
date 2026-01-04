import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils.dart';
import '../../widgets/common_widgets.dart';

class CompanyProfileView extends StatelessWidget {
  final Function(BuildContext, SettingsProvider) onEditProfile;

  const CompanyProfileView({super.key, required this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SettingsProvider>();
    return LayoutBuilder(builder: (context, constraints) {
      final isCompact = constraints.maxWidth < 1000;
      final margin = isCompact ? 20.0 : 32.0;
      // Use split view if enough space (e.g. tablet/desktop landscape)
      final bool useSplitView = constraints.maxWidth > 600;

      // Ensure we fill the available space from the parent
      return SizedBox.expand(
        child: Padding(
          padding: EdgeInsets.all(margin),
          child: FrostedGlassCard(
            padding: const EdgeInsets.all(32),
            width: double.infinity,
            child: useSplitView
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                          flex: 4,
                          child: _buildIdentityContent(context, state)),
                      const VerticalDivider(
                          width: 48, thickness: 1, color: Color(0xFFEEEEEE)),
                      Expanded(
                          flex: 6, child: _buildDetailsContent(context, state)),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildIdentityContent(context, state),
                        const Divider(
                            height: 48, thickness: 1, color: Color(0xFFEEEEEE)),
                        _buildDetailsContent(context, state),
                      ],
                    ),
                  ),
          ),
        ),
      );
    });
  }

  Widget _buildIdentityContent(BuildContext context, SettingsProvider state) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 20),
        // Logo
        Container(
          width: 140,
          height: 140,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF5B58EB).withValues(alpha: 0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 15))
              ]),
          child: ClipOval(
            child: state.companyLogoPath != null
                ? getUniversalImage(state.companyLogoPath!, fit: BoxFit.cover)
                : Container(
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFFE3F2FD), Color(0xFFF3E5F5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(70)),
                    child: const Icon(Icons.business_rounded,
                        size: 60, color: Color(0xFF5B58EB))),
          ),
        ),
        const SizedBox(height: 32),
        Text(state.companyName,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1F36),
                letterSpacing: -0.5)),
        const SizedBox(height: 12),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
                color: const Color(0xFF5B58EB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_rounded,
                    size: 16, color: Color(0xFF5B58EB)),
                SizedBox(width: 8),
                Text("Medical Representative",
                    style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5B58EB),
                        fontWeight: FontWeight.bold)),
              ],
            )),
        const SizedBox(height: 24),
        ElevatedButton.icon(
            onPressed: () => onEditProfile(context, state),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF5B58EB),
                elevation: 0,
                shadowColor: Colors.transparent,
                side: const BorderSide(color: Color(0xFF5B58EB)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
            icon: const Icon(Icons.edit, size: 20),
            label: const Text("Edit Details")),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildDetailsContent(BuildContext context, SettingsProvider state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Contact Information",
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1F36))),
        const SizedBox(height: 16),
        Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            _buildInfoRow(
                Icons.person_outline, "Representative Name", state.userName),
            _buildDivider(),
            _buildInfoRow(
                Icons.email_outlined, "Email Address", state.contactEmail),
            _buildDivider(),
            _buildInfoRow(
                Icons.phone_outlined, "Phone Number", state.contactPhone),
            _buildDivider(),
            _buildInfoRow(Icons.location_on_outlined, "Region / Territory",
                state.location),
            _buildDivider(),
            _buildInfoRow(
                Icons.verified_user_outlined, "License ID", "MR-2024-8859"),
          ],
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Divider(height: 1, color: Colors.blue.withValues(alpha: 0.08)));
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFF5B58EB).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: const Color(0xFF5B58EB), size: 20),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1F36),
                      fontSize: 16)),
            ],
          ),
        ),
      ],
    );
  }
}
