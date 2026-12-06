import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// New modular providers (fully migrated)
import '../providers/settings_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/doctors_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/appointments_provider.dart';
import '../widgets/common_widgets.dart';
import '../widgets/in_app_image_picker.dart';
import '../utils.dart'; // Import utils for getUniversalImage
import 'package:intl/intl.dart';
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
  final TextEditingController _searchCtrl = TextEditingController();

  // Helper to map index to view ID for NavigationProvider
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
    // Use modular providers
    var settingsProvider = context.watch<SettingsProvider>();
    var navigationProvider = context.watch<NavigationProvider>();
    var appointmentsProvider = context.watch<AppointmentsProvider>();
    var inventoryProvider = context.watch<InventoryProvider>();
    var doctorsProvider = context.watch<DoctorsProvider>();

    // Calculate Notification Count
    int notificationCount = 0;

    // 1. Upcoming Appointments
    notificationCount += appointmentsProvider.upcomingAppointments.length;

    // 2. Low Stock Items (< 20)
    notificationCount += inventoryProvider.lowStockCount;

    // 3. Birthdays (Today & Tomorrow)
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    for (final cat in doctorsProvider.categories) {
      for (final doc in cat.doctors) {
        if (doc.dob.isEmpty) continue;
        try {
          final parts = doc.dob.split('/'); // d/m/y
          if (parts.length == 3) {
            final d = int.parse(parts[0]);
            final m = int.parse(parts[1]);
            if ((d == now.day && m == now.month) ||
                (d == tomorrow.day && m == tomorrow.month)) {
              notificationCount++;
            }
          }
        } catch (_) {}
      }
    }

    // Global Error Listener for SettingsProvider
    if (settingsProvider.hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(settingsProvider.errorMessage!)));
        settingsProvider.clearError();
      });
    }

    // Dynamic views list - most screens now use providers internally
    final List<Widget> views = [
      const CRMDashboard(),
      const DoctorsListView(),
      const ReportsScreen(),
      const InventoryScreen(),
      const ScheduleScreen(),
      const ExpenseScreen(),
      CompanyProfileView(onEditProfile: _showEditProfileDialog),
      const SettingsScreen()
    ];

    // Handle view change from NavigationProvider
    if (navigationProvider.currentView != 'dashboard') {
      int targetIndex = 0;
      switch (navigationProvider.currentView) {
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
              _buildSidebar(context, settingsProvider, navigationProvider),
              Expanded(
                child: Column(
                  children: [
                    _buildHeader(context, settingsProvider, navigationProvider,
                        notificationCount),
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

  void _showEditProfileDialog(
      BuildContext context, SettingsProvider settingsProvider) {
    final nameCtrl = TextEditingController(text: settingsProvider.userName);
    final companyCtrl =
        TextEditingController(text: settingsProvider.companyName);
    final emailCtrl =
        TextEditingController(text: settingsProvider.contactEmail);
    final phoneCtrl =
        TextEditingController(text: settingsProvider.contactPhone);
    final locCtrl = TextEditingController(text: settingsProvider.location);

    // Helper for building text fields with consistent style
    Widget buildField(String label, IconData icon, TextEditingController ctrl,
        {TextInputType? type}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: ctrl,
          keyboardType: type ?? TextInputType.text,
          style: const TextStyle(
              color: Color(0xFF1A1F36), fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: Colors.grey.shade600),
            floatingLabelStyle: const TextStyle(color: Color(0xFF5B58EB)),
            prefixIcon: Icon(icon, size: 20, color: const Color(0xFF5B58EB)),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF5B58EB), width: 2)),
            filled: true,
            fillColor: Colors.grey.withValues(alpha: 0.05),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
        ),
      );
    }

    showDialog(
        context: context,
        builder: (ctx) => Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              insetPadding: const EdgeInsets.all(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 450),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text("Edit Company Profile",
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1F36))),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(top: 12),
                        children: [
                          buildField("Representative Name",
                              Icons.person_outline, nameCtrl,
                              type: TextInputType.name),
                          buildField(
                              "Company Name", Icons.business, companyCtrl,
                              type: TextInputType.text),
                          buildField(
                              "Email Address", Icons.email_outlined, emailCtrl,
                              type: TextInputType.emailAddress),
                          buildField(
                              "Phone Number", Icons.phone_outlined, phoneCtrl,
                              type: TextInputType.phone),
                          buildField("Region / Location",
                              Icons.location_on_outlined, locCtrl,
                              type: TextInputType.text),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                // Don't pop dialog, just pick image
                                final result =
                                    await InAppImagePicker.pickSingleImage(ctx);
                                if (result != null) {
                                  settingsProvider.setCompanyLogoPath(result);
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  side: const BorderSide(
                                      color: Color(0xFF5B58EB)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              icon: const Icon(
                                  Icons.add_photo_alternate_rounded,
                                  size: 20,
                                  color: Color(0xFF5B58EB)),
                              label: const Text("Change Profile User Picture",
                                  style: TextStyle(
                                      color: Color(0xFF5B58EB),
                                      fontWeight: FontWeight.bold)),
                            ),
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: TextButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              child: Text("Cancel",
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                              onPressed: () {
                                settingsProvider.updateProfileDetails(
                                    name: nameCtrl.text,
                                    company: companyCtrl.text,
                                    email: emailCtrl.text,
                                    phone: phoneCtrl.text,
                                    loc: locCtrl.text);
                                Navigator.pop(ctx);
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF5B58EB),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              child: const Text("Save Changes",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ));
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getFirstName(String fullName) {
    if (fullName.trim().isEmpty) return 'Guest';
    return fullName.trim().split(' ')[0];
  }

  Widget _buildSidebar(BuildContext context, SettingsProvider settingsProvider,
      NavigationProvider navigationProvider) {
    return Container(
      width: 260,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        // Multi-layer shadows for floating effect on all platforms
        boxShadow: [
          // Primary shadow - creates depth
          BoxShadow(
              color: const Color(0xFF1A237E).withValues(alpha: 0.12),
              blurRadius: 30,
              offset: const Offset(0, 15),
              spreadRadius: 0),
          // Secondary shadow - softer ambient
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 5),
              spreadRadius: 0),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              // Gradient for glass sheen effect
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.92),
                  Colors.white.withValues(alpha: 0.80),
                ],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.95), width: 1.5),
            ),
            child: Column(
              children: [
                const SizedBox(
                    height: 12), // Reduced from 40 to align with header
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
                            _buildNavItem(0, Icons.dashboard_rounded,
                                "Dashboard", navigationProvider),
                            _buildNavItem(1, Icons.people_rounded, "Doctors",
                                navigationProvider),
                            _buildNavItem(2, Icons.analytics_rounded, "Reports",
                                navigationProvider),
                            _buildNavItem(3, Icons.inventory_2_rounded,
                                "Inventory", navigationProvider),
                            _buildNavItem(4, Icons.calendar_month_rounded,
                                "Schedule", navigationProvider),
                            _buildNavItem(5, Icons.receipt_long_rounded,
                                "Expenses", navigationProvider),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, String label, NavigationProvider navProvider) {
    final isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ScaleTap(
        onPressed: () {
          setState(() => _selectedIndex = index);
          navProvider.setView(_getViewId(index));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF5B58EB).withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: isSelected
                ? Border.all(
                    color: const Color(0xFF5B58EB).withValues(alpha: 0.2))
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
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF5B58EB)
                        : Colors.grey.shade700,
                    fontSize: 14),
              )
            ],
          ),
        ),
      ),
    );
  }

  String _getViewTitle(String view) {
    if (view == 'dashboard') return 'Overview';
    if (view == 'doctors') return 'All Doctors';
    if (view == 'reports') return 'Analytics';
    if (view == 'inventory') return 'Inventory';
    if (view == 'schedule') return 'Schedule';
    if (view == 'expenses') return 'Expenses';
    if (view == 'company') return 'Company';
    if (view == 'settings') return 'Settings';
    return 'Overview';
  }

  Widget _buildHeader(BuildContext context, SettingsProvider settingsProvider,
      NavigationProvider navigationProvider, int notificationCount) {
    // Sync Search Controller
    if (_searchCtrl.text != navigationProvider.searchQuery) {
      _searchCtrl.text = navigationProvider.searchQuery;
      _searchCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _searchCtrl.text.length));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (navigationProvider.currentView != 'doctors' &&
              navigationProvider.currentView != 'inventory')
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    navigationProvider.currentView == 'dashboard'
                        ? _getGreeting()
                        : _getViewTitle(navigationProvider.currentView),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A237E),
                      letterSpacing: -0.5,
                      height: 1.1, // Reduced line height
                    ),
                  ),
                  Text(
                    navigationProvider.currentView == 'dashboard'
                        ? _getFirstName(settingsProvider.userName)
                        : DateFormat('EEEE, d MMMM').format(DateTime.now()),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF5B58EB),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          if (navigationProvider.currentView == 'doctors' ||
              navigationProvider.currentView == 'inventory')
            Expanded(
              child: Container(
                height: 50,
                margin: const EdgeInsets.only(right: 24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  // Enhanced shadows for floating effect
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF1A237E).withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8)),
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.95),
                              Colors.white.withValues(alpha: 0.85),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9))),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => navigationProvider.setSearchQuery(v),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          filled: false,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 14),
                          border: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          hintText:
                              navigationProvider.currentView == 'inventory'
                                  ? "Search inventory..."
                                  : "Search doctor name...",
                          hintStyle: TextStyle(
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500),
                          icon: const Icon(Icons.search,
                              color: Color(0xFF5B58EB)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              // Notification Button - Enhanced for Windows
              ScaleTap(
                onPressed: () => _showNotificationDialog(context),
                child: Badge(
                  isLabelVisible: notificationCount > 0,
                  label: Text("$notificationCount"),
                  backgroundColor: Colors.redAccent,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color:
                                const Color(0xFF1A237E).withValues(alpha: 0.10),
                            blurRadius: 15,
                            offset: const Offset(0, 8)),
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 5,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.95),
                                  Colors.white.withValues(alpha: 0.85),
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9))),
                          child: const Icon(Icons.notifications_none_rounded,
                              color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 24),

              // Glass User Badge (Top Right) - Enhanced for Windows
              PopupMenuButton<String>(
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                tooltip: "Account",
                onSelected: (val) {
                  if (val == 'company') {
                    setState(() => _selectedIndex = 6);
                    navigationProvider.setView('company');
                  }
                  if (val == 'settings') {
                    setState(() => _selectedIndex = 7);
                    navigationProvider.setView('settings');
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'company',
                    child: Row(children: [
                      Icon(Icons.business_center_rounded,
                          color: Color(0xFF5B58EB), size: 20),
                      SizedBox(width: 12),
                      Text("Company Profile",
                          style: TextStyle(fontWeight: FontWeight.w500))
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'settings',
                    child: Row(children: [
                      Icon(Icons.settings_rounded,
                          color: Colors.grey, size: 20),
                      SizedBox(width: 12),
                      Text("Settings",
                          style: TextStyle(fontWeight: FontWeight.w500))
                    ]),
                  ),
                ],
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color:
                              const Color(0xFF1A237E).withValues(alpha: 0.10),
                          blurRadius: 15,
                          offset: const Offset(0, 8)),
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 5,
                          offset: const Offset(0, 3)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withValues(alpha: 0.95),
                                Colors.white.withValues(alpha: 0.85),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9))),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white,
                              backgroundImage:
                                  settingsProvider.companyLogoPath != null
                                      ? getUniversalImageProvider(
                                          settingsProvider.companyLogoPath!)
                                      : null,
                              child: settingsProvider.companyLogoPath == null
                                  ? const Icon(Icons.person,
                                      size: 18, color: Colors.grey)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(settingsProvider.userName,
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
    // Use modular providers for data access
    var appointmentsProvider = context.read<AppointmentsProvider>();
    var inventoryProvider = context.read<InventoryProvider>();
    var doctorsProvider = context.read<DoctorsProvider>();

    final upcomingAppointments = appointmentsProvider.upcomingAppointments;

    // Filter using InventoryProvider and correct threshold (< 20)
    final lowStockItems = inventoryProvider.lowStockItems;

    // BIRTHDAY LOGIC
    final birthdays = <Map<String, String>>[];
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));

    for (final cat in doctorsProvider.categories) {
      for (final doc in cat.doctors) {
        if (doc.dob.isEmpty) continue;
        try {
          final parts = doc.dob.split('/'); // d/m/y
          if (parts.length == 3) {
            final d = int.parse(parts[0]);
            final m = int.parse(parts[1]);

            if (d == now.day && m == now.month) {
              birthdays.add({
                'name': doc.name,
                'msg': 'Happening Today!',
                'type': 'today'
              });
            } else if (d == tomorrow.day && m == tomorrow.month) {
              birthdays.add({
                'name': doc.name,
                'msg': 'Coming up Tomorrow',
                'type': 'tomorrow'
              });
            }
          }
        } catch (_) {}
      }
    }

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
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        width: 340,
                        constraints: const BoxConstraints(maxHeight: 500),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10))
                            ]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.notifications_active_rounded,
                                    color: Color(0xFF5B58EB), size: 20),
                                SizedBox(width: 8),
                                Text("Updates & Alerts",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1A1F36))),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Expanded(
                              child: (upcomingAppointments.isEmpty &&
                                      lowStockItems.isEmpty &&
                                      birthdays.isEmpty)
                                  ? Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle_outline,
                                              size: 40,
                                              color: Colors.grey
                                                  .withValues(alpha: 0.5)),
                                          const SizedBox(height: 10),
                                          Text("All caught up!",
                                              style: TextStyle(
                                                  color: Colors.grey.shade600)),
                                        ],
                                      ),
                                    )
                                  : ListView(
                                      shrinkWrap: true,
                                      children: [
                                        // BIRTHDAYS
                                        if (birthdays.isNotEmpty) ...[
                                          const Text("🎂 Birthdays",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.pinkAccent)),
                                          const SizedBox(height: 8),
                                          ...birthdays.map((b) =>
                                              _buildNotificationItem(
                                                  "Dr. ${b['name']}'s Birthday",
                                                  b['msg']!,
                                                  icon: Icons.cake_rounded,
                                                  iconColor:
                                                      Colors.pinkAccent)),
                                          const Divider(height: 24),
                                        ],

                                        if (lowStockItems.isNotEmpty) ...[
                                          const Text("⚠️ Low Stock Alert",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.redAccent)),
                                          const SizedBox(height: 8),
                                          ...lowStockItems.map((item) =>
                                              _buildNotificationItem(
                                                  "Low stock: ${item.name}",
                                                  "Only ${item.quantity} left!",
                                                  icon: Icons.warning_rounded,
                                                  iconColor: Colors.redAccent)),
                                          const Divider(height: 24),
                                        ],
                                        if (upcomingAppointments
                                            .isNotEmpty) ...[
                                          const Text("📅 Upcoming",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.grey)),
                                          const SizedBox(height: 8),
                                          ...upcomingAppointments.map((appt) {
                                            final timeStr =
                                                "${appt.date.day}/${appt.date.month} at ${appt.date.hour}:${appt.date.minute.toString().padLeft(2, '0')}";
                                            return _buildNotificationItem(
                                                "Meeting with ${appt.doctorName}",
                                                timeStr,
                                                icon: Icons
                                                    .calendar_today_rounded,
                                                iconColor:
                                                    const Color(0xFF5B58EB));
                                          }),
                                        ]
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

  Widget _buildNotificationItem(String title, String subtitle,
      {IconData? icon, Color? iconColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 5,
                offset: const Offset(0, 2))
          ]),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: (iconColor ?? Colors.blue).withValues(alpha: 0.1),
                shape: BoxShape.circle),
            child: Icon(icon ?? Icons.circle,
                size: 16, color: iconColor ?? Colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1F36))),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600))
              ],
            ),
          )
        ],
      ),
    );
  }
}
