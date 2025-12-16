import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../utils.dart';
import '../../widgets/dialogs.dart';
import '../doctor_profile_screen.dart';

class DoctorsListView extends StatefulWidget {
  final AppState state;
  const DoctorsListView({super.key, required this.state});

  @override
  State<DoctorsListView> createState() => _DoctorsListViewState();
}

class _DoctorsListViewState extends State<DoctorsListView> {
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.state.searchQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    // Sync controller if state changes externally (e.g. category change clears search)
    if (_searchCtrl.text != state.searchQuery) {
      _searchCtrl.text = state.searchQuery;
      _searchCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _searchCtrl.text.length));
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
                              value: "${state.totalDoctors}",
                              subtitle: "Target Territory",
                              icon: Icons.people_rounded,
                              gradientColors: const [
                                Color(0xFF5C6BC0),
                                Color(0xFF7986CB)
                              ]),
                        ),
                      ),
                      const SizedBox(width: 24),
                      const Expanded(
                        child: StaggeredItem(
                          index: 1,
                          child: CRMStatCard(
                              title: "Active This Month",
                              value: "85",
                              subtitle: "Visited",
                              icon: Icons.calendar_month_rounded,
                              gradientColors: [
                                Color(0xFF7E57C2),
                                Color(0xFF9575CD)
                              ]),
                        ),
                      ),
                      const SizedBox(width: 24),
                      const Expanded(
                        child: StaggeredItem(
                          index: 2,
                          child: CRMStatCard(
                              title: "New Added",
                              value: "5",
                              subtitle: "This Week",
                              icon: Icons.person_add_rounded,
                              gradientColors: [
                                Color(0xFF42A5F5),
                                Color(0xFF64B5F6)
                              ]),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Categories Row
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
                                physics: const AlwaysScrollableScrollPhysics(),
                                itemCount: state.categories.length,
                                itemBuilder: (context, index) {
                                  final cat = state.categories[index];
                                  final isSel =
                                      state.selectedCategoryId == cat.id;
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
                                                              FontWeight.bold),
                                                      textAlign:
                                                          TextAlign.center),
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              16)),
                                                  children: [
                                                    SimpleDialogOption(
                                                      onPressed: () {
                                                        Navigator.pop(ctx);
                                                        showInputDialog(
                                                            context,
                                                            "Rename Category",
                                                            (val) => state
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
                                                                horizontal: 20),
                                                        child: Row(children: [
                                                          Icon(Icons.edit,
                                                              size: 20,
                                                              color:
                                                                  Colors.blue),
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
                                                                      content: Text(
                                                                          "Are you sure you want to delete '${cat.name}'?"),
                                                                      actions: [
                                                                        TextButton(
                                                                            onPressed: () =>
                                                                                Navigator.pop(delCtx),
                                                                            child: const Text("Cancel")),
                                                                        TextButton(
                                                                            onPressed:
                                                                                () {
                                                                              state.removeCategory(cat.id);
                                                                              Navigator.pop(delCtx);
                                                                            },
                                                                            child:
                                                                                const Text("Delete", style: TextStyle(color: Colors.red))),
                                                                      ],
                                                                    ));
                                                      },
                                                      child: const Padding(
                                                        padding: EdgeInsets
                                                            .symmetric(
                                                                vertical: 8,
                                                                horizontal: 20),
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
                                        onSelected: (v) =>
                                            state.selectCategory(cat.id),
                                        selectedColor: const Color(0xFFE3F2FD),
                                        backgroundColor:
                                            Colors.white.withValues(alpha: 0.8),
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
                                                    ? Colors.blue
                                                        .withValues(alpha: 0.2)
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
                            onTap: () => showInputDialog(context,
                                "New Category", (v) => state.addCategory(v)),
                            borderRadius: BorderRadius.circular(25),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color:
                                          Colors.blue.withValues(alpha: 0.3))),
                              child: const Icon(Icons.add, color: Colors.blue),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Main Content Card
                StaggeredItem(
                  index: 5,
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
                                  flex: 3,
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
                                      style: TextStyle(
                                          color: Color(0xFF9094A6),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                          letterSpacing: 1))),
                              SizedBox(width: 40),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFEEEEEE)),

                        // Doctors List
                        Builder(builder: (context) {
                          List<Doctor> displayedDoctors = [];
                          Map<String, Category> doctorCategoryMap = {};

                          if (state.searchQuery.trim().isEmpty) {
                            if (state.selectedCategoryId != null) {
                              try {
                                final cat = state.categories.firstWhere(
                                    (c) => c.id == state.selectedCategoryId);
                                displayedDoctors = List.from(cat.doctors);
                                for (var d in displayedDoctors) {
                                  doctorCategoryMap[d.id] = cat;
                                }
                              } catch (e) {
                                debugPrint("Error finding category: $e");
                              }
                            }
                          } else {
                            for (var cat in state.categories) {
                              for (var doc in cat.doctors) {
                                if (doc.name.toLowerCase().contains(
                                    state.searchQuery.toLowerCase())) {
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
                                final hospitals = [
                                  "City Heart Centre",
                                  "Hope Clinic",
                                  "General Hospital",
                                  "Patel Clinic"
                                ];
                                final visits = [
                                  "2 days ago",
                                  "1 week ago",
                                  "Yesterday",
                                  "Today"
                                ];
                                final hospital =
                                    hospitals[index % hospitals.length];
                                final visit = visits[index % visits.length];

                                return HoverCard(
                                  onTap: () => Navigator.push(
                                      context,
                                      FadeRoute(
                                          page: DoctorProfileScreen(
                                              category: parentCat,
                                              doctor: doc))),
                                  child: Container(
                                    color: Colors
                                        .transparent, // Let HoverCard handle bg
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 8),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Row(
                                            children: [
                                              Hero(
                                                tag: 'doctor_avatar_${doc.id}',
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
                                                          Icons.person_rounded,
                                                          color:
                                                              Color(0xFF5B58EB),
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
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: 15,
                                                          color: Color(
                                                              0xFF1A1F36))),
                                                  const SizedBox(height: 4),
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
                                                    color:
                                                        Colors.grey.shade600))),
                                        Expanded(
                                            flex: 2,
                                            child: Text(visit,
                                                style: TextStyle(
                                                    fontSize: 14,
                                                    color:
                                                        Colors.grey.shade600))),
                                        SizedBox(
                                          width: 40,
                                          child: PopupMenuButton<String>(
                                              icon: Icon(
                                                  Icons.more_horiz_rounded,
                                                  color: Colors.grey.shade400,
                                                  size: 20),
                                              onSelected: (v) {
                                                if (v == 'delete') {
                                                  state.removeDoctor(
                                                      parentCat.id, doc.id);
                                                }
                                                if (v == 'rename') {
                                                  showInputDialog(
                                                      context,
                                                      "Rename Doctor",
                                                      (val) => state
                                                          .updateDoctorInfo(
                                                              parentCat.id,
                                                              doc.id,
                                                              name: val),
                                                      initialValue: doc.name);
                                                }
                                              },
                                              itemBuilder: (c) => [
                                                    const PopupMenuItem(
                                                        value: 'rename',
                                                        child: Row(children: [
                                                          Icon(
                                                              Icons
                                                                  .edit_rounded,
                                                              size: 18,
                                                              color:
                                                                  Colors.blue),
                                                          SizedBox(width: 12),
                                                          Text("Rename")
                                                        ])),
                                                    const PopupMenuItem(
                                                        value: 'delete',
                                                        child: Row(children: [
                                                          Icon(
                                                              Icons
                                                                  .delete_outline_rounded,
                                                              size: 18,
                                                              color:
                                                                  Colors.red),
                                                          SizedBox(width: 12),
                                                          Text("Delete",
                                                              style: TextStyle(
                                                                  color: Colors
                                                                      .red))
                                                        ]))
                                                  ]),
                                        )
                                      ],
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
          Positioned(
            bottom: 32,
            right: 32,
            child: GlassActionButton(
              icon: Icons.add,
              label: "Add Doctor",
              color: Colors.indigo,
              // Customizing shadow color locally would require more props,
              // but standard Indigo shadow/blur from class is fine or we can assume default.
              // The previous button was Orange. The user requested "make this button style to all...".
              // So we stick to the Class default (Indigo/Purple shadow, white text).
              // If they want Orange, we can pass color, but GlassButton uses color for text/icon/shadow.
              // Let's use standard style for consistency.
              onPressed: () => showInputDialog(context, "New Doctor Name",
                  (val) => state.addDoctor(state.selectedCategoryId!, val)),
            ),
          ),
        ],
      );
    });
  }
}
