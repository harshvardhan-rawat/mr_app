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
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Force Row to take full width
              SizedBox(
                width: double.infinity,
                child: Row(
                  children: [
                    Expanded(
                      child: CRMStatCard(
                          title: "Total Doctors",
                          value: "${state.totalDoctors}",
                          subtitle: "Target Territory",
                          icon: Icons.people_rounded,
                          color: const Color(0xFF5B58EB)),
                    ),
                    const SizedBox(width: 24),
                    const Expanded(
                      child: CRMStatCard(
                          title: "Active This Month",
                          value: "85",
                          subtitle: "Visited",
                          icon: Icons.calendar_month_rounded,
                          color: Color(0xFF00BFA5)),
                    ),
                    const SizedBox(width: 24),
                    const Expanded(
                      child: CRMStatCard(
                          title: "New Added",
                          value: "5",
                          subtitle: "This Week",
                          icon: Icons.person_add_rounded,
                          color: Color(0xFFFF4081)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Search Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(30),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.5)),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.blue.withOpacity(0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5))
                        ]),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => state.setSearchQuery(v),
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
                        hintText: "Search doctor name...",
                        hintStyle: TextStyle(
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500),
                        icon:
                            const Icon(Icons.search, color: Color(0xFF5B58EB)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Categories Row
              SizedBox(
                width: double.infinity,
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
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
                              final isSel = state.selectedCategoryId == cat.id;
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
                                                  textAlign: TextAlign.center),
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
                                                                cat.id, val),
                                                        initialValue: cat.name);
                                                  },
                                                  child: const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            vertical: 8,
                                                            horizontal: 20),
                                                    child: Row(children: [
                                                      Icon(Icons.edit,
                                                          size: 20,
                                                          color: Colors.blue),
                                                      SizedBox(width: 12),
                                                      Text("Rename Category")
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
                                                                            Navigator.pop(
                                                                                delCtx),
                                                                        child: const Text(
                                                                            "Cancel")),
                                                                    TextButton(
                                                                        onPressed:
                                                                            () {
                                                                          state.removeCategory(
                                                                              cat.id);
                                                                          Navigator.pop(
                                                                              delCtx);
                                                                        },
                                                                        child: const Text(
                                                                            "Delete",
                                                                            style:
                                                                                TextStyle(color: Colors.red))),
                                                                  ],
                                                                ));
                                                  },
                                                  child: const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            vertical: 8,
                                                            horizontal: 20),
                                                    child: Row(children: [
                                                      Icon(Icons.delete_outline,
                                                          size: 20,
                                                          color: Colors.red),
                                                      SizedBox(width: 12),
                                                      Text("Delete Category",
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.red))
                                                    ]),
                                                  ),
                                                ),
                                              ],
                                            ));
                                  },
                                  child: ChoiceChip(
                                    label: Text(cat.name),
                                    selected: isSel,
                                    onSelected: (v) =>
                                        state.selectCategory(cat.id),
                                    selectedColor: const Color(0xFFE3F2FD),
                                    backgroundColor:
                                        Colors.white.withOpacity(0.8),
                                    labelStyle: TextStyle(
                                        color: isSel
                                            ? const Color(0xFF1565C0)
                                            : Colors.black87,
                                        fontWeight: isSel
                                            ? FontWeight.bold
                                            : FontWeight.normal),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        side: BorderSide(
                                            color: isSel
                                                ? Colors.blue.withOpacity(0.2)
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
                        onTap: () => showInputDialog(context, "New Category",
                            (v) => state.addCategory(v)),
                        borderRadius: BorderRadius.circular(25),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.blue.withOpacity(0.3))),
                          child: const Icon(Icons.add, color: Colors.blue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Main Content Card
              FrostedGlassCard(
                width: double.infinity, // Force full width
                padding: const EdgeInsets.all(0),
                // Inner padding handled by list
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                      child: Row(
                        children: const [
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
                              child: Text("SPECIALTY",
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
                            for (var d in displayedDoctors)
                              doctorCategoryMap[d.id] = cat;
                          } catch (e) {}
                        }
                      } else {
                        for (var cat in state.categories) {
                          for (var doc in cat.doctors) {
                            if (doc.name
                                .toLowerCase()
                                .contains(state.searchQuery.toLowerCase())) {
                              displayedDoctors.add(doc);
                              doctorCategoryMap[doc.id] = cat;
                            }
                          }
                        }
                      }

                      if (displayedDoctors.isEmpty)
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
                                  style: TextStyle(color: Colors.grey.shade500),
                                ),
                              ],
                            )));

                      return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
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
                                          category: parentCat, doctor: doc))),
                              child: Container(
                                color: Colors
                                    .transparent, // Let HoverCard handle bg
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 16),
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
                                                      .withOpacity(0.1),
                                              backgroundImage: doc.imagePath !=
                                                      null
                                                  ? getUniversalImageProvider(
                                                      doc.imagePath!)
                                                  : null,
                                              child: doc.imagePath == null
                                                  ? Text(
                                                      doc.name.substring(0, 1),
                                                      style: const TextStyle(
                                                          color:
                                                              Color(0xFF5B58EB),
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 16))
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Text(doc.name,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15,
                                                  color: Color(0xFF1A1F36))),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                        flex: 2,
                                        child: Text(parentCat.name,
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade800))),
                                    Expanded(
                                        flex: 2,
                                        child: Text(hospital,
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade600))),
                                    Expanded(
                                        flex: 2,
                                        child: Text(visit,
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade600))),
                                    SizedBox(
                                      width: 40,
                                      child: PopupMenuButton<String>(
                                          icon: Icon(Icons.more_horiz_rounded,
                                              color: Colors.grey.shade400,
                                              size: 20),
                                          onSelected: (v) {
                                            if (v == 'delete')
                                              state.removeDoctor(
                                                  parentCat.id, doc.id);
                                            if (v == 'rename')
                                              showInputDialog(
                                                  context,
                                                  "Rename Doctor",
                                                  (val) =>
                                                      state.updateDoctorInfo(
                                                          parentCat.id, doc.id,
                                                          name: val),
                                                  initialValue: doc.name);
                                          },
                                          itemBuilder: (c) => [
                                                const PopupMenuItem(
                                                    value: 'rename',
                                                    child: Row(children: [
                                                      Icon(Icons.edit_rounded,
                                                          size: 18,
                                                          color: Colors.blue),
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
                                                          color: Colors.red),
                                                      SizedBox(width: 12),
                                                      Text("Delete",
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.red))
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
            ],
          ),
        ),
        Positioned(
          bottom: 32,
          right: 32,
          child: InkWell(
            onTap: () => showInputDialog(context, "New Doctor Name",
                (val) => state.addDoctor(state.selectedCategoryId!, val)),
            borderRadius: BorderRadius.circular(30),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFF7043).withOpacity(0.8),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.orange.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 5))
                      ]),
                  child: Row(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.add, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text("Add Doctor",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13))
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
