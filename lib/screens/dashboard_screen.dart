import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../widgets/common_widgets.dart';
import 'dart:ui'; // For ImageFilter
import '../utils.dart'; // Import utils for getUniversalImage
import '../utils/error_handler.dart';
import 'dashboard_views/crm_dashboard.dart';
import 'dashboard_views/doctors_list.dart';
import 'dashboard_views/company_profile.dart';
import 'reports_screen.dart';
import 'inventory_screen.dart';
import 'schedule_screen.dart';
import 'expense_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  // Helper to map index to view ID for AppState
  String _getViewId(int index) {
    if (index == 0) return 'dashboard';
    if (index == 1) return 'doctors';
    if (index == 2) return 'reports';
    if (index == 3) return 'inventory';
    if (index == 4) return 'schedule';
    if (index == 5) return 'expenses';
    if (index == 6) return 'company';
    if (index == 7) return 'settings';
    return 'dashboard';
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();

    // Global Error Listener
    if (state.hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ErrorHandler.showSnackBar(context, state.errorMessage!);
        state.clearError();
      });
    }

    // Dynamic views list to inject state
    final List<Widget> views = [
      CRMDashboard(state: state),
      DoctorsListView(state: state),
      const ReportsScreen(),
      const InventoryScreen(),
      const ScheduleScreen(),
      const ExpenseScreen(),
      CompanyProfileView(state: state, onEditProfile: _showEditProfileDialog),
      const SettingsScreen()
    ];

    // Handle view change from state
    if (state.currentView != 'dashboard') {
      int targetIndex = 0;
      switch (state.currentView) {
        case 'doctors':
          targetIndex = 1;
          break;
        case 'reports':
          targetIndex = 2;
          break;
        case 'inventory':
          targetIndex = 3;
          break;
        case 'schedule':
          targetIndex = 4;
          break;
        case 'expenses':
          targetIndex = 5;
          break;
        case 'company':
          targetIndex = 6;
          break;
        case 'settings':
          targetIndex = 7;
          break;
        default:
          targetIndex = 0;
      }

      if (_selectedIndex != targetIndex) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          setState(() {
            _selectedIndex = targetIndex;
          });
        });
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8), // Light base
      body: Stack(
        children: [
          const Positioned.fill(child: MeshGradientBackground()),
          Row(
            children: [
              _buildSidebar(context, state),
              Expanded(
                child: Column(
                  children: [
                    _buildHeader(context, state),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            alignment: Alignment.topLeft,
                            children: <Widget>[
                              ...previousChildren,
                              if (currentChild != null) currentChild,
                            ],
                          );
                        },
                        child: KeyedSubtree(
                            key: ValueKey(_selectedIndex),
                            child: views[_selectedIndex]),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController(text: state.userName);
    final companyCtrl = TextEditingController(text: state.companyName);
    final emailCtrl = TextEditingController(text: state.contactEmail);
    final phoneCtrl = TextEditingController(text: state.contactPhone);
    final locCtrl = TextEditingController(text: state.location);

    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text("Edit Company Profile"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: "Representative Name")),
                    TextField(
                        controller: companyCtrl,
                        decoration:
                            const InputDecoration(labelText: "Company Name")),
                    TextField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(labelText: "Email")),
                    TextField(
                        controller: phoneCtrl,
                        decoration: const InputDecoration(labelText: "Phone")),
                    TextField(
                        controller: locCtrl,
                        decoration: const InputDecoration(
                            labelText: "Region/Location")),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                        onPressed: () {
                          state.updateCompanyLogo();
                        },
                        icon: const Icon(Icons.image),
                        label: const Text("Change Logo"))
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel")),
                TextButton(
                    onPressed: () {
                      state.updateProfileDetails(
                          name: nameCtrl.text,
                          company: companyCtrl.text,
                          email: emailCtrl.text,
                          phone: phoneCtrl.text,
                          loc: locCtrl.text);
                      Navigator.pop(ctx);
                    },
                    child: const Text("Save")),
              ],
            ));
  }

  Widget _buildSidebar(BuildContext context, AppState state) {
    return Container(
      width: 260,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65), // Light glass
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.8)),
        boxShadow: [
          BoxShadow(
              color: Colors.blue.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                        height: 45,
                        child: getUniversalImage('assets/logotransp.png',
                            fit: BoxFit.contain))
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _buildNavItem(
                              0, Icons.dashboard_rounded, "Dashboard", state),
                          _buildNavItem(
                              1, Icons.people_rounded, "Doctors", state),
                          _buildNavItem(
                              2, Icons.analytics_rounded, "Reports", state),
                          _buildNavItem(
                              3, Icons.inventory_2_rounded, "Inventory", state),
                          _buildNavItem(4, Icons.calendar_month_rounded,
                              "Schedule", state),
                          _buildNavItem(
                              5, Icons.receipt_long_rounded, "Expenses", state),
                        ],
                      ),
                    ),
                    const Divider(height: 32, color: Colors.black12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          _buildNavItem(6, Icons.business_center_rounded,
                              "Company Profile", state),
                          _buildNavItem(
                              7, Icons.settings_rounded, "Settings", state),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, AppState state) {
    final isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() => _selectedIndex = index);
            state.setView(_getViewId(index));
          },
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF5B58EB).withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: isSelected
                  ? Border.all(color: const Color(0xFF5B58EB).withOpacity(0.2))
                  : null,
            ),
            child: Row(
              children: [
                Icon(icon,
                    size: 20,
                    color: isSelected
                        ? const Color(0xFF5B58EB)
                        : Colors.grey.shade600),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF5B58EB)
                          : Colors.grey.shade700,
                      fontSize: 14),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Welcome,",
                  style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                      letterSpacing: -0.5)),
              Text(state.userName,
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1F36),
                      height: 1.2,
                      letterSpacing: -0.5)),
            ],
          ),
          Row(
            children: [
              // Notification Button
              ClipRRect(
                borderRadius: BorderRadius.circular(50),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.65),
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: Colors.white.withOpacity(0.8)),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.blue.withOpacity(0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 10))
                        ]),
                    child: IconButton(
                      icon: const Icon(Icons.notifications_none_rounded,
                          color: Colors.grey),
                      onPressed: () => _showNotificationDialog(context),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 24),

              // Glass User Badge (Top Right)
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        setState(() => _selectedIndex = 7);
                        state.setView('settings');
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.65),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.8)),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.blue.withOpacity(0.05),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10))
                            ]),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white,
                              backgroundImage: state.companyLogoPath != null
                                  ? getUniversalImageProvider(
                                      state.companyLogoPath!)
                                  : null,
                              child: state.companyLogoPath == null
                                  ? const Icon(Icons.person,
                                      size: 18, color: Colors.grey)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(state.userName,
                                style: const TextStyle(
                                    color: Color(0xFF1A1F36),
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  void _showNotificationDialog(BuildContext context) {
    showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: "Notifications",
        pageBuilder: (ctx, anim1, anim2) {
          return Stack(
            children: [
              Positioned(
                top: 80,
                right: 120,
                child: Material(
                  color: Colors.transparent,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        width: 320,
                        height: 400,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9), // Light bg
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.blue.withOpacity(0.1),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10))
                            ]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Notifications",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1F36))),
                            const SizedBox(height: 16),
                            Expanded(
                              child: ListView(
                                children: [
                                  _buildNotificationItem(
                                      "Upcoming visit with Dr. Sharma in 30 mins",
                                      "Just now"),
                                  _buildNotificationItem(
                                      "New inventory stock arrived",
                                      "2 hours ago"),
                                  _buildNotificationItem(
                                      "Monthly report is ready to view",
                                      "Yesterday"),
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
            ],
          );
        },
        transitionBuilder: (ctx, anim1, anim2, child) {
          return FadeTransition(opacity: anim1, child: child);
        });
  }

  Widget _buildNotificationItem(String text, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
                color: Color(0xFF5B58EB), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.normal,
                        color: Color(0xFF1A1F36))),
                const SizedBox(height: 4),
                Text(time,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
              ],
            ),
          )
        ],
      ),
    );
  }
}
