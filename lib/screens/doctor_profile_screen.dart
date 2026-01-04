import 'dart:ui';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../utils/image_helper.dart';
import '../../models/data_models.dart';
import '../../providers/doctors_provider.dart';
import '../../providers/reports_provider.dart';
import '../../providers/appointments_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../utils.dart';
import 'visual_aid_screen.dart';

class DoctorProfileScreen extends StatefulWidget {
  final Category category;
  final Doctor doctor;
  const DoctorProfileScreen(
      {required this.category, required this.doctor, super.key});
  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen>
    with SingleTickerProviderStateMixin {
  void _showEditDoctorDialog(
      BuildContext context, DoctorsProvider doctorsProvider, Doctor doc) async {
    final nameCtrl = TextEditingController(text: doc.name);
    final hospCtrl = TextEditingController(text: doc.hospital);
    final phoneCtrl = TextEditingController(text: doc.phone);
    final emailCtrl = TextEditingController(text: doc.email);
    final addrCtrl = TextEditingController(text: doc.address);
    final dobCtrl = TextEditingController(text: doc.dob);
    String? tempImagePath = doc.imagePath;
    bool isPicking = false;

    // Helper for building text fields with consistent style
    Widget buildField(String label, IconData icon, TextEditingController ctrl,
        {TextInputType? type, bool readOnly = false, VoidCallback? onTap}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: ctrl,
          keyboardType: type ?? TextInputType.text,
          readOnly: readOnly,
          onTap: onTap,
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
        builder: (ctx) => Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: StatefulBuilder(builder: (context, setSt) {
                  return Dialog(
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
                          const Text("Edit Doctor Details",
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
                                // Image Picker
                                Center(
                                  child: GestureDetector(
                                    onTap: () async {
                                      if (isPicking) return;
                                      setSt(() => isPicking = true);
                                      try {
                                        final String? imagePath =
                                            await ImageHelper
                                                .pickAndSaveImageWithContext(
                                          context,
                                          prefix: 'doctor_${doc.id}',
                                        );
                                        if (context.mounted &&
                                            imagePath != null) {
                                          setSt(
                                              () => tempImagePath = imagePath);
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                                  content: Text(
                                                      "Error picking image: $e")));
                                        }
                                      } finally {
                                        if (context.mounted) {
                                          setSt(() => isPicking = false);
                                        }
                                      }
                                    },
                                    child: Column(
                                      children: [
                                        Stack(
                                          alignment: Alignment.bottomRight,
                                          children: [
                                            Container(
                                              width: 80,
                                              height: 80,
                                              decoration: BoxDecoration(
                                                  color: Colors.grey.shade200,
                                                  shape: BoxShape.circle),
                                              child: isPicking
                                                  ? const CircularProgressIndicator()
                                                  : ClipOval(
                                                      child: tempImagePath !=
                                                              null
                                                          ? getUniversalImage(
                                                              tempImagePath!,
                                                              fit: BoxFit.cover)
                                                          : const Center(
                                                              child: Icon(
                                                                  Icons
                                                                      .add_a_photo,
                                                                  color: Colors
                                                                      .grey,
                                                                  size: 24)),
                                                    ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                  color: Color(0xFF5B58EB),
                                                  shape: BoxShape.circle,
                                                  boxShadow: [
                                                    BoxShadow(
                                                        color: Colors.black26,
                                                        blurRadius: 4)
                                                  ]),
                                              child: const Icon(Icons.edit,
                                                  color: Colors.white,
                                                  size: 16),
                                            )
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        const Text("Tap to change photo",
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                // Fields
                                buildField(
                                    "Name", Icons.person_outline, nameCtrl,
                                    type: TextInputType.name),
                                buildField("Hospital / Clinic",
                                    Icons.local_hospital_outlined, hospCtrl),
                                buildField(
                                    "Phone", Icons.phone_outlined, phoneCtrl,
                                    type: TextInputType.phone),
                                buildField(
                                    "Email", Icons.email_outlined, emailCtrl,
                                    type: TextInputType.emailAddress),
                                buildField("Address",
                                    Icons.location_on_outlined, addrCtrl),
                                buildField("Date of Birth", Icons.cake_outlined,
                                    dobCtrl,
                                    readOnly: true, onTap: () async {
                                  DateTime? pickedDate = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(1950),
                                      lastDate: DateTime.now());
                                  if (pickedDate != null) {
                                    setSt(() {
                                      dobCtrl.text =
                                          "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
                                    });
                                  }
                                }),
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
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12))),
                                    child: Text("Cancel",
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w600))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                    onPressed: () {
                                      // Sync to DoctorsProvider
                                      doctorsProvider.updateDoctorInfo(
                                          widget.category.id, doc.id,
                                          name: nameCtrl.text,
                                          hospital: hospCtrl.text,
                                          phone: phoneCtrl.text,
                                          email: emailCtrl.text,
                                          address: addrCtrl.text,
                                          dob: dobCtrl.text,
                                          imagePath: tempImagePath);

                                      Navigator.pop(ctx);
                                    },
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF5B58EB),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12))),
                                    child: const Text("Save Changes",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold))),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ));
  }

// ... Inside State class
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var doctorsProvider = context.watch<DoctorsProvider>();
    // ... (rest of data fetching logic) ...
    Category currentCat;
    Doctor currentDoc;
    try {
      currentCat = doctorsProvider.categories
          .firstWhere((c) => c.id == widget.category.id);
      currentDoc =
          currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id);
    } catch (e) {
      return const SizedBox();
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.white,
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          final isKeyboardVisible =
              MediaQuery.of(context).viewInsets.bottom > 0;
          return (_tabController.index == 0 && !isKeyboardVisible)
              ? GradientFloatingActionButton(
                  icon: Icons.create_new_folder_rounded,
                  label: "New Folder",
                  onPressed: () => showInputDialog(
                      context,
                      "Visual Aid Name",
                      (val) => doctorsProvider.addVisualAid(
                          widget.category.id, widget.doctor.id, val)),
                )
              : const SizedBox();
        },
      ),
// ... body follows ...
      body: Stack(
        children: [
          // 1. BACKGROUND
          const Positioned.fill(child: MeshGradientBackground()),

          // 2. CONTENT
          SafeArea(
            child: Column(
              children: [
                StaggeredItem(
                  index: 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(4, 16, 16, 16),
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFF5B58EB)
                                        .withValues(alpha: 0.1),
                                    blurRadius: 40,
                                    offset: const Offset(0, 15))
                              ]),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Integrated Back Button
                                  Transform.translate(
                                    offset: const Offset(-10, 0),
                                    child: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        icon: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            color: Color(0xFF1A1F36),
                                            size: 20),
                                        onPressed: () =>
                                            Navigator.pop(context)),
                                  ),
                                  Hero(
                                    tag: "avatar_${currentDoc.id}",
                                    child: Container(
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              width: 2),
                                          boxShadow: [
                                            BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.1),
                                                blurRadius: 15)
                                          ]),
                                      child: CircleAvatar(
                                        radius: 32, // Slightly smaller
                                        backgroundColor: Colors.blue.shade50,
                                        backgroundImage:
                                            currentDoc.imagePath != null
                                                ? getUniversalImageProvider(
                                                    currentDoc.imagePath!)
                                                : null,
                                        child: currentDoc.imagePath == null
                                            ? Text(
                                                currentDoc.name.substring(0, 1),
                                                style: const TextStyle(
                                                    fontSize: 24,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.blue))
                                            : null,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(currentDoc.name,
                                                  style: const TextStyle(
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Color(0xFF1A1F36),
                                                      letterSpacing: -0.5),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _buildGlassIconButton(
                                                    Icons.phone,
                                                    Colors.green.shade700,
                                                    () => currentDoc
                                                            .phone.isNotEmpty
                                                        ? launchUrl(Uri.parse(
                                                            "tel:${currentDoc.phone}"))
                                                        : null),
                                                const SizedBox(width: 8),
                                                _buildGlassIconButton(
                                                    Icons.mail,
                                                    Colors.blue.shade700,
                                                    () => currentDoc
                                                            .email.isNotEmpty
                                                        ? launchUrl(Uri.parse(
                                                            "mailto:${currentDoc.email}"))
                                                        : null),
                                                const SizedBox(width: 8),
                                                _buildGlassIconButton(
                                                    Icons.edit_rounded,
                                                    const Color(0xFF1A1F36),
                                                    () => _showEditDoctorDialog(
                                                        context,
                                                        doctorsProvider,
                                                        currentDoc)),
                                              ],
                                            )
                                          ],
                                        ),
                                        Wrap(
                                          spacing: 12,
                                          runSpacing: 4,
                                          children: [
                                            if (currentDoc.dob.isNotEmpty)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.cake_rounded,
                                                      size: 14,
                                                      color:
                                                          Colors.pink.shade400),
                                                  const SizedBox(width: 4),
                                                  Text(currentDoc.dob,
                                                      style: TextStyle(
                                                          color: Colors
                                                              .grey.shade900,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500)),
                                                ],
                                              ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.business_rounded,
                                                    size: 14,
                                                    color:
                                                        Colors.grey.shade800),
                                                const SizedBox(width: 4),
                                                ConstrainedBox(
                                                    constraints:
                                                        const BoxConstraints(
                                                            maxWidth: 150),
                                                    child: Text(
                                                      currentDoc.hospital
                                                              .isNotEmpty
                                                          ? currentDoc.hospital
                                                          : "Hospital not set",
                                                      style: TextStyle(
                                                          color: Colors
                                                              .grey.shade900,
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    )),
                                              ],
                                            ),
                                            if (currentDoc.address.isNotEmpty)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                      Icons.location_on_rounded,
                                                      size: 14,
                                                      color:
                                                          Colors.grey.shade800),
                                                  const SizedBox(width: 4),
                                                  ConstrainedBox(
                                                    constraints:
                                                        const BoxConstraints(
                                                            maxWidth: 150),
                                                    child: Text(
                                                        currentDoc.address,
                                                        style: TextStyle(
                                                            color: Colors
                                                                .grey.shade900,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w500),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                StaggeredItem(
                  index: 1,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.all(4),
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(27),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6)),
                      boxShadow: [
                        BoxShadow(
                            color:
                                const Color(0xFF5B58EB).withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10))
                      ],
                    ),
                    child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab, // Fill the tab
                        indicator: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              Color(0xFF5B58EB),
                              Color(0xFF6B68F0)
                            ]), // Purple Gradient
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                  color: const Color(0xFF5B58EB)
                                      .withValues(alpha: 0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6))
                            ]),
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey.shade800,
                        labelStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5),
                        dividerColor: Colors.transparent,
                        tabs: const [
                          Tab(text: "Presentations"),
                          Tab(text: "Timeline")
                        ]),
                  ),
                ),

                const SizedBox(height: 24),

                // BODY CONTENT (TAB VIEW)
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildVisualAidsGrid(
                          context, doctorsProvider, currentCat, currentDoc),
                      _buildTimelineTab(
                          context,
                          context.watch<ReportsProvider>().reports,
                          context.watch<AppointmentsProvider>().appointments,
                          currentDoc),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineTab(BuildContext context, List<CallReport> allReports,
      List<Appointment> allAppointments, Doctor doc) {
    // 1. Gather Data (Reports & Appointments)
    final reports = allReports.where((r) => r.doctorName == doc.name).toList();
    final appointments =
        allAppointments.where((a) => a.doctorName == doc.name).toList();

    // 2. Create Timeline Events
    List<Map<String, dynamic>> events = [];

    for (var r in reports) {
      events.add({
        "type": "report",
        "date": r.date,
        "title": "Visit Completed",
        "subtitle":
            "Presented '${r.visualAidName}'\n${r.durationSeconds ~/ 60}m duration",
        "icon": Icons.check_circle_rounded,
        "color": Colors.green,
        "detail": r.feedbackNotes
      });
    }

    for (var a in appointments) {
      events.add({
        "type": "appointment",
        "date": a.date,
        "title": "Upcoming Visit",
        "subtitle": "Detailed discussion schedule",
        "icon": Icons.calendar_today_rounded,
        "color": Colors.orange,
        "detail": a.notes
      });
    }

    // Sort: Latest first
    events.sort(
        (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    if (events.isEmpty) {
      return Center(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white)),
            child: Icon(Icons.history_toggle_off_rounded,
                size: 40, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          Text("No interaction history found",
              style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  shadows: [
                    Shadow(
                        color: Colors.white.withValues(alpha: 0.8),
                        blurRadius: 2,
                        offset: const Offset(1, 1))
                  ])),
        ],
      ));
    }

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
        },
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(events.length, (index) {
            final event = events[index];
            final date = event['date'] as DateTime;
            final isLast = index == events.length - 1;

            return StaggeredItem(
              index: index,
              child: Container(
                width: 300, // Wider for better proportions
                margin: const EdgeInsets.only(right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Date Label (Enhanced Contrast)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        DateFormat('MMM d').format(date).toUpperCase(),
                        style: TextStyle(
                            color: Colors.indigo.shade900, // Darker color
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 2. Connector Line & Dot (Enhanced)
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6), // Larger dot
                          decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: (event['color'] as Color)
                                      .withValues(alpha: 0.5),
                                  width: 2),
                              boxShadow: [
                                BoxShadow(
                                    color: (event['color'] as Color)
                                        .withValues(alpha: 0.3),
                                    blurRadius: 8)
                              ]),
                          child: Icon(event['icon'],
                              size: 14, color: event['color']),
                        ),
                        Expanded(
                          child: Container(
                            height: 3, // Thicker line
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(1.5),
                                gradient: LinearGradient(colors: [
                                  (event['color'] as Color)
                                      .withValues(alpha: 0.3),
                                  isLast
                                      ? Colors.transparent
                                      : Colors.grey.shade300
                                ])),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 3. The Card (Reduced Height / Padding)
                    Container(
                      constraints: const BoxConstraints(
                          minHeight: 180), // Flexible height
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(20), // Slightly reduced padding
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 1.5),
                          boxShadow: [
                            BoxShadow(
                                color: const Color(0xFF5B58EB)
                                    .withValues(alpha: 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 10)),
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 5,
                                offset: const Offset(0, 2))
                          ]),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min, // Wrap content
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                                color: (event['color'] as Color)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              (event['type'] as String).toUpperCase(),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  color: event['color']),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(event['title'],
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  height: 1.1,
                                  color: Color(0xFF1A1F36))),
                          const SizedBox(height: 6),
                          Text(event['subtitle'],
                              maxLines: 10, // Increased maxLines
                              style: TextStyle(
                                  color: Colors.grey.shade700, // Darker text
                                  fontSize: 13, // Slightly smaller
                                  height: 1.3,
                                  fontWeight: FontWeight.w500)),
                          if ((event['detail'] as String).isNotEmpty) ...[
                            const SizedBox(
                                height: 16), // Use SizedBox instead of Spacer
                            Container(
                              padding: const EdgeInsets.all(12),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.grey.shade200)),
                              child: Text("\"${event['detail']}\"",
                                  maxLines: 4, // Allow more lines
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey.shade600)),
                            )
                          ]
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildGlassIconButton(
      IconData icon, Color color, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7))),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildVisualAidsGrid(BuildContext context,
      DoctorsProvider doctorsProvider, Category cat, Doctor doc) {
    if (doc.visualAids.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: StaggeredItem(
            index: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, // Don't take max height
              children: [
                Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5))),
                    child: Icon(Icons.folder_off_rounded,
                        size: 50, color: Colors.grey.withValues(alpha: 0.5))),
                const SizedBox(height: 20),
                Text("No presentations yet",
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800)),
                Text("Create a new folder to get started",
                    style:
                        TextStyle(fontSize: 13, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ),
      );
    }
    return GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 80),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            childAspectRatio: 1.15,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16),
        itemCount: doc.visualAids.length,
        itemBuilder: (context, index) {
          final aid = doc.visualAids[index];
          return StaggeredItem(
            index: index + 1,
            child: HoverCard(
              onTap: () => Navigator.push(
                  context,
                  FadeRoute(
                      page: VisualAidDetailScreen(
                          category: cat, doctor: doc, visualAid: aid))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.6),
                            width: 1.5),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ]),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: Colors.blue.withValues(alpha: 0.1),
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.folder_special_rounded,
                                    color: Colors.amber, size: 20)),
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_horiz_rounded,
                                  color: Colors.grey.shade600, size: 20),
                              onSelected: (val) {
                                if (val == 'rename') {
                                  showInputDialog(context, "Rename Folder",
                                      (newName) {
                                    doctorsProvider.renameVisualAid(
                                        cat.id, doc.id, aid.id, newName);
                                  }, initialValue: aid.name);
                                } else if (val == 'delete') {
                                  showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                            title: const Text("Delete Folder?"),
                                            content: Text(
                                                "Are you sure you want to delete '${aid.name}' and all its slides?"),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx),
                                                  child: const Text("Cancel")),
                                              TextButton(
                                                  onPressed: () {
                                                    doctorsProvider
                                                        .removeVisualAid(cat.id,
                                                            doc.id, aid.id);
                                                    Navigator.pop(ctx);
                                                  },
                                                  style: TextButton.styleFrom(
                                                      foregroundColor:
                                                          Colors.red),
                                                  child: const Text("Delete")),
                                            ],
                                          ));
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                    value: 'rename',
                                    child: Row(children: [
                                      Icon(Icons.edit_rounded,
                                          color: Colors.blue, size: 18),
                                      SizedBox(width: 8),
                                      Text("Rename")
                                    ])),
                                const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(children: [
                                      Icon(Icons.delete_outline,
                                          color: Colors.red, size: 18),
                                      SizedBox(width: 8),
                                      Text("Delete",
                                          style: TextStyle(color: Colors.red))
                                    ]))
                              ],
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(aid.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF1A1F36))),
                        const SizedBox(height: 6),
                        Text("${aid.slidePaths.length} Slides",
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        });
  }
}
