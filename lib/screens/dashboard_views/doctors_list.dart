import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
// New modular providers (fully migrated)
import '../../providers/doctors_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/appointments_provider.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../utils.dart';
import '../../widgets/dialogs.dart';
import '../doctor_profile_screen.dart';

class DoctorsListView extends StatefulWidget {
  const DoctorsListView({super.key});

  @override
  State<DoctorsListView> createState() => _DoctorsListViewState();
}

class _DoctorsListViewState extends State<DoctorsListView> {
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    // Initialize with empty - will sync in build
    _searchCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use modular providers
    final doctorsProvider = context.watch<DoctorsProvider>();
    final navigationProvider = context.watch<NavigationProvider>();
    final reportsProvider = context.watch<ReportsProvider>(); // Watch for stats
    // Access other providers for cleanup
    final appointmentsProvider = context.read<AppointmentsProvider>();

    // Calculate "Active This Month" - unique doctors with reports this month
    final now = DateTime.now();
    final thisMonthReports = reportsProvider.reports
        .where((r) => r.date.year == now.year && r.date.month == now.month)
        .toList();
    final activeThisMonth =
        thisMonthReports.map((r) => r.doctorName).toSet().length;

    // Calculate "New Added This Week" - doctors added in the last 7 days
    final oneWeekAgo = now.subtract(const Duration(days: 7));
    final allDoctors =
        doctorsProvider.categories.expand((c) => c.doctors).toList();
    final newAddedThisWeek =
        allDoctors.where((d) => d.createdAt.isAfter(oneWeekAgo)).length;

    // Sync controller if state changes externally (e.g. category change clears search)
    if (_searchCtrl.text != navigationProvider.searchQuery) {
      _searchCtrl.text = navigationProvider.searchQuery;
      _searchCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _searchCtrl.text.length));
    }

    // Auto-select first category if none is selected
    if (navigationProvider.selectedCategoryId == null &&
        doctorsProvider.categories.isNotEmpty &&
        navigationProvider.searchQuery.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigationProvider.selectCategory(doctorsProvider.categories.first.id);
      });
    }

    return LayoutBuilder(builder: (context, constraints) {
      final isCompact = constraints.maxWidth < 1000;
      final margin = isCompact ? 20.0 : 32.0;
      return Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margin, 0, margin, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (navigationProvider.searchQuery.isEmpty) ...[
                  // Force Row to take full width
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: StaggeredItem(
                            index: 0,
                            child: CRMStatCard(
                                title: "Total Doctors",
                                value: "${doctorsProvider.totalDoctors}",
                                subtitle: "Target Territory",
                                icon: Icons.people_rounded,
                                gradientColors: const [
                                  Color(0xFF5C6BC0),
                                  Color(0xFF7986CB)
                                ]),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: StaggeredItem(
                            index: 1,
                            child: CRMStatCard(
                                title: "Active This Month",
                                value: "$activeThisMonth",
                                subtitle: "Visited",
                                icon: Icons.calendar_month_rounded,
                                gradientColors: const [
                                  Color(0xFF7E57C2),
                                  Color(0xFF9575CD)
                                ]),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: StaggeredItem(
                            index: 2,
                            child: CRMStatCard(
                                title: "New Added",
                                value: "$newAddedThisWeek",
                                subtitle: "This Week",
                                icon: Icons.person_add_rounded,
                                gradientColors: const [
                                  Color(0xFF42A5F5),
                                  Color(0xFF64B5F6)
                                ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredItem(
                    index: 3,
                    child: SizedBox(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: ScrollConfiguration(
                                behavior:
                                    ScrollConfiguration.of(context).copyWith(
                                  dragDevices: {
                                    PointerDeviceKind.touch,
                                    PointerDeviceKind.mouse,
                                  },
                                ),
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount: doctorsProvider.categories.length,
                                  itemBuilder: (context, index) {
                                    final cat =
                                        doctorsProvider.categories[index];
                                    final isSel =
                                        navigationProvider.selectedCategoryId ==
                                            cat.id;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: GestureDetector(
                                        onLongPress: () {
                                          showDialog(
                                              context: context,
                                              builder: (ctx) => SimpleDialog(
                                                    title: Text(
                                                        "Manage '${cat.name}'",
                                                        style: const TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                        textAlign:
                                                            TextAlign.center),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        16)),
                                                    children: [
                                                      SimpleDialogOption(
                                                        onPressed: () {
                                                          Navigator.pop(ctx);
                                                          showInputDialog(
                                                              context,
                                                              "Rename Category",
                                                              (val) => doctorsProvider
                                                                  .renameCategory(
                                                                      cat.id,
                                                                      val),
                                                              initialValue:
                                                                  cat.name);
                                                        },
                                                        child: const Padding(
                                                          padding: EdgeInsets
                                                              .symmetric(
                                                                  vertical: 8,
                                                                  horizontal:
                                                                      20),
                                                          child: Row(children: [
                                                            Icon(Icons.edit,
                                                                size: 20,
                                                                color: Colors
                                                                    .blue),
                                                            SizedBox(width: 12),
                                                            Text(
                                                                "Rename Category")
                                                          ]),
                                                        ),
                                                      ),
                                                      const Divider(),
                                                      SimpleDialogOption(
                                                        onPressed: () {
                                                          Navigator.pop(ctx);
                                                          showDialog(
                                                              context: context,
                                                              builder:
                                                                  (delCtx) =>
                                                                      AlertDialog(
                                                                        title: const Text(
                                                                            "Delete Category?"),
                                                                        content:
                                                                            Text("Are you sure you want to delete '${cat.name}'?"),
                                                                        actions: [
                                                                          TextButton(
                                                                              onPressed: () => Navigator.pop(delCtx),
                                                                              child: const Text("Cancel")),
                                                                          TextButton(
                                                                              onPressed: () {
                                                                                doctorsProvider.removeCategory(cat.id);
                                                                                Navigator.pop(delCtx);
                                                                              },
                                                                              child: const Text("Delete", style: TextStyle(color: Colors.red))),
                                                                        ],
                                                                      ));
                                                        },
                                                        child: const Padding(
                                                          padding: EdgeInsets
                                                              .symmetric(
                                                                  vertical: 8,
                                                                  horizontal:
                                                                      20),
                                                          child: Row(children: [
                                                            Icon(
                                                                Icons
                                                                    .delete_outline,
                                                                size: 20,
                                                                color:
                                                                    Colors.red),
                                                            SizedBox(width: 12),
                                                            Text(
                                                                "Delete Category",
                                                                style: TextStyle(
                                                                    color: Colors
                                                                        .red))
                                                          ]),
                                                        ),
                                                      ),
                                                    ],
                                                  ));
                                        },
                                        child: ChoiceChip(
                                          label: Text(cat.name),
                                          labelPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 4, vertical: 0),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 8),
                                          selected: isSel,
                                          onSelected: (v) => navigationProvider
                                              .selectCategory(cat.id),
                                          selectedColor:
                                              const Color(0xFFE3F2FD),
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.8),
                                          labelStyle: TextStyle(
                                              color: isSel
                                                  ? const Color(0xFF1565C0)
                                                  : Colors.black87,
                                              fontWeight: isSel
                                                  ? FontWeight.bold
                                                  : FontWeight.normal),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              side: BorderSide(
                                                  color: isSel
                                                      ? Colors.blue.withValues(
                                                          alpha: 0.2)
                                                      : Colors.grey.shade200)),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Tooltip(
                            message: "Add New Category",
                            child: InkWell(
                              onTap: () => showInputDialog(
                                  context,
                                  "New Category",
                                  (v) => doctorsProvider.addCategory(v)),
                              borderRadius: BorderRadius.circular(25),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                    color: Colors.blue.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.blue
                                            .withValues(alpha: 0.3))),
                                child:
                                    const Icon(Icons.add, color: Colors.blue),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                StaggeredItem(
                  index: 4,
                  child: FrostedGlassCard(
                    width: double.infinity, // Force full width
                    padding: const EdgeInsets.all(0),
                    // Inner padding handled by list
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Row
                        Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          alignment: Alignment
                              .center, // Vertically center the row content
                          child: const Row(
                            children: [
                              Expanded(
                                  flex: 6,
                                  child: Text("DOCTOR",
                                      style: TextStyle(
                                          color: Color(0xFF9094A6),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                          letterSpacing: 1))),
                              Expanded(
                                  flex: 2,
                                  child: Text("HOSPITAL",
                                      style: TextStyle(
                                          color: Color(0xFF9094A6),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                          letterSpacing: 1))),
                              Expanded(
                                  flex: 2,
                                  child: Text("LAST VISIT",
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          color: Color(0xFF9094A6),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                          letterSpacing: 1))),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFEEEEEE)),

                        // Doctors List
                        Builder(builder: (context) {
                          List<Doctor> displayedDoctors = [];
                          Map<String, Category> doctorCategoryMap = {};

                          if (navigationProvider.searchQuery.trim().isEmpty) {
                            if (navigationProvider.selectedCategoryId != null) {
                              try {
                                final cat = doctorsProvider.categories
                                    .firstWhere((c) =>
                                        c.id ==
                                        navigationProvider.selectedCategoryId);
                                displayedDoctors = List.from(cat.doctors);
                                for (var d in displayedDoctors) {
                                  doctorCategoryMap[d.id] = cat;
                                }
                              } catch (e) {
                                debugPrint("Error finding category: $e");
                              }
                            }
                          } else {
                            for (var cat in doctorsProvider.categories) {
                              for (var doc in cat.doctors) {
                                if (doc.name.toLowerCase().contains(
                                    navigationProvider.searchQuery
                                        .toLowerCase())) {
                                  displayedDoctors.add(doc);
                                  doctorCategoryMap[doc.id] = cat;
                                }
                              }
                            }
                          }

                          if (displayedDoctors.isEmpty) {
                            return Padding(
                                padding: const EdgeInsets.all(40),
                                child: Center(
                                    child: Column(
                                  children: [
                                    Icon(Icons.search_off_rounded,
                                        size: 48, color: Colors.grey.shade300),
                                    const SizedBox(height: 16),
                                    Text(
                                      "No doctors found",
                                      style: TextStyle(
                                          color: Colors.grey.shade500),
                                    ),
                                  ],
                                )));
                          }

                          // OPTIMIZED: Better scroll performance
                          return ListView.separated(
                              padding:
                                  EdgeInsets.zero, // Remove implicit padding
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              addAutomaticKeepAlives: false, // Less memory
                              addRepaintBoundaries: true, // Isolate repaints
                              itemCount: displayedDoctors.length,
                              separatorBuilder: (c, i) => const Divider(
                                  height: 1,
                                  color: Color(0xFFF5F5F7),
                                  indent: 24,
                                  endIndent: 24),
                              itemBuilder: (context, index) {
                                final doc = displayedDoctors[index];
                                final parentCat = doctorCategoryMap[doc.id]!;
                                // Use actual doctor's hospital, not fake data
                                final hospital = doc.hospital.isNotEmpty
                                    ? doc.hospital
                                    : "No hospital set";
                                // TODO: Calculate actual last visit from reports
                                final visit = "";

                                return StaggeredItem(
                                  index: index +
                                      5, // Offset based on previous 4 items
                                  child: HoverCard(
                                    onTap: () => Navigator.push(
                                        context,
                                        FadeRoute(
                                            page: DoctorProfileScreen(
                                                category: parentCat,
                                                doctor: doc))),
                                    onLongPress: () {
                                      showDialog(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                                title: const Text(
                                                    "Delete Doctor?"),
                                                content: Text(
                                                    "Are you sure you want to delete Dr. ${doc.name}?"),
                                                actions: [
                                                  TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                              context),
                                                      child:
                                                          const Text("Cancel")),
                                                  TextButton(
                                                      onPressed: () {
                                                        // CLEANUP FIRST: Delete associated data BEFORE removing doctor
                                                        appointmentsProvider
                                                            .deleteAppointmentsForDoctor(
                                                                doc.id);
                                                        reportsProvider
                                                            .deleteReportsForDoctor(
                                                                doc.id,
                                                                doctorName:
                                                                    doc.name);

                                                        // NOW remove the doctor
                                                        doctorsProvider
                                                            .removeDoctor(
                                                                parentCat.id,
                                                                doc.id);
                                                        Navigator.pop(context);
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(SnackBar(
                                                                content: Text(
                                                                    "Deleted Dr. ${doc.name}")));
                                                      },
                                                      child: const Text(
                                                          "Delete",
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.red))),
                                                ],
                                              ));
                                    },
                                    child: Container(
                                      color: Colors
                                          .transparent, // Let HoverCard handle bg
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 6,
                                            child: Row(
                                              children: [
                                                Hero(
                                                  tag:
                                                      'doctor_avatar_${doc.id}',
                                                  child: CircleAvatar(
                                                    radius: 20,
                                                    backgroundColor:
                                                        const Color(0xFF5B58EB)
                                                            .withValues(
                                                                alpha: 0.1),
                                                    backgroundImage: (doc
                                                                    .imagePath !=
                                                                null &&
                                                            doc.imagePath!
                                                                .isNotEmpty)
                                                        ? getUniversalImageProvider(
                                                            doc.imagePath!)
                                                        : null,
                                                    child: (doc.imagePath ==
                                                                null ||
                                                            doc.imagePath!
                                                                .isEmpty)
                                                        ? const Icon(
                                                            Icons
                                                                .person_rounded,
                                                            color: Color(
                                                                0xFF5B58EB),
                                                            size: 24)
                                                        : null,
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(doc.name,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontSize: 15,
                                                            color: Color(
                                                                0xFF1A1F36))),
                                                    const SizedBox(height: 2),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 6,
                                                          vertical: 1),
                                                      decoration: BoxDecoration(
                                                          color: const Color(
                                                                  0xFF5B58EB)
                                                              .withValues(
                                                                  alpha: 0.1),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(4)),
                                                      child: Text(
                                                        parentCat.name,
                                                        style: const TextStyle(
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: Color(
                                                                0xFF5B58EB)),
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                              flex: 2,
                                              child: Text(hospital,
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors
                                                          .grey.shade600))),
                                          Expanded(
                                              flex: 2,
                                              child: Text(visit,
                                                  textAlign: TextAlign.right,
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors
                                                          .grey.shade600))),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              });
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (View.of(context).viewInsets.bottom == 0)
            Positioned(
              bottom: 32,
              right: 32,
              child: GradientFloatingActionButton(
                icon: Icons.add,
                label: "Add Doctor",
                onPressed: () {
                  // Check if a category is selected
                  if (navigationProvider.selectedCategoryId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            "Please create a category first using the + button above"),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    return;
                  }
                  showInputDialog(
                      context,
                      "New Doctor Name",
                      (val) => doctorsProvider.addDoctor(
                          navigationProvider.selectedCategoryId!, val));
                },
              ),
            ),
        ],
      );
    });
  }
}
