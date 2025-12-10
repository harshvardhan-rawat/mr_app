import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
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

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  void _showEditDoctorDialog(
      BuildContext context, AppState state, Doctor doc) async {
    final nameCtrl = TextEditingController(text: doc.name);
    final hospCtrl = TextEditingController(text: doc.hospital);
    final phoneCtrl = TextEditingController(text: doc.phone);
    final emailCtrl = TextEditingController(text: doc.email);
    final addrCtrl = TextEditingController(text: doc.address);
    final dobCtrl = TextEditingController(text: doc.dob);
    String? tempImagePath = doc.imagePath;

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(builder: (context, setState) {
              return AlertDialog(
                title: const Text("Edit Doctor Details"),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final XFile? image = await ImagePicker()
                              .pickImage(source: ImageSource.gallery);
                          if (image != null) {
                            setState(() => tempImagePath = image.path);
                          }
                        },
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: tempImagePath != null
                              ? getUniversalImageProvider(tempImagePath!)
                              : null,
                          child: tempImagePath == null
                              ? const Icon(Icons.add_a_photo,
                                  color: Colors.grey, size: 24)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text("Tap to change photo",
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 16),
                      TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                              labelText: "Name",
                              prefixIcon: Icon(Icons.person))),
                      const SizedBox(height: 10),
                      TextField(
                          controller: hospCtrl,
                          decoration: const InputDecoration(
                              labelText: "Hospital / Clinic",
                              prefixIcon: Icon(Icons.local_hospital))),
                      const SizedBox(height: 10),
                      TextField(
                          controller: phoneCtrl,
                          decoration: const InputDecoration(
                              labelText: "Phone",
                              prefixIcon: Icon(Icons.phone))),
                      const SizedBox(height: 10),
                      TextField(
                          controller: emailCtrl,
                          decoration: const InputDecoration(
                              labelText: "Email",
                              prefixIcon: Icon(Icons.email))),
                      const SizedBox(height: 10),
                      TextField(
                          controller: addrCtrl,
                          decoration: const InputDecoration(
                              labelText: "Address / Room No",
                              prefixIcon: Icon(Icons.location_on))),
                      const SizedBox(height: 10),
                      TextField(
                        controller: dobCtrl,
                        decoration: const InputDecoration(
                            labelText: "Date of Birth",
                            prefixIcon: Icon(Icons.cake)),
                        readOnly: true,
                        onTap: () async {
                          DateTime? pickedDate = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(1950),
                              lastDate: DateTime.now());
                          if (pickedDate != null) {
                            setState(() {
                              dobCtrl.text =
                                  "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel")),
                  ElevatedButton(
                      onPressed: () {
                        state.updateDoctorInfo(widget.category.id, doc.id,
                            name: nameCtrl.text,
                            hospital: hospCtrl.text,
                            phone: phoneCtrl.text,
                            email: emailCtrl.text,
                            address: addrCtrl.text,
                            dob: dobCtrl.text,
                            imagePath: tempImagePath);
                        Navigator.pop(ctx);
                      },
                      child: const Text("Save Changes"))
                ],
              );
            }));
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    Category currentCat;
    Doctor currentDoc;
    try {
      currentCat =
          state.categories.firstWhere((c) => c.id == widget.category.id);
      currentDoc =
          currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id);
    } catch (e) {
      return const SizedBox();
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.white.withOpacity(0.2),
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
            side: BorderSide(color: Colors.white.withOpacity(0.4))),
        icon: const Icon(Icons.create_new_folder_rounded, color: Colors.white),
        label: const Text("New Folder",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        onPressed: () => showInputDialog(
            context,
            "Visual Aid Name",
            (val) =>
                state.addVisualAid(widget.category.id, widget.doctor.id, val)),
      ),
      body: Stack(
        children: [
          // 1. BACKGROUND
          const Positioned.fill(child: MeshGradientBackground()),

          // 2. CONTENT
          SafeArea(
            child: Column(
              children: [
                // HEADER
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.6)),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10))
                            ]),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                    icon: const Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        color: Color(0xFF1A1F36)),
                                    onPressed: () => Navigator.pop(context)),
                                Row(
                                  children: [
                                    _buildGlassIconButton(
                                        Icons.phone,
                                        Colors.green.shade700,
                                        () => currentDoc.phone.isNotEmpty
                                            ? launchUrl(Uri.parse(
                                                "tel:${currentDoc.phone}"))
                                            : null),
                                    const SizedBox(width: 8),
                                    _buildGlassIconButton(
                                        Icons.mail,
                                        Colors.blue.shade700,
                                        () => currentDoc.email.isNotEmpty
                                            ? launchUrl(Uri.parse(
                                                "mailto:${currentDoc.email}"))
                                            : null),
                                    const SizedBox(width: 8),
                                    _buildGlassIconButton(
                                        Icons.edit,
                                        const Color(0xFF1A1F36),
                                        () => _showEditDoctorDialog(
                                            context, state, currentDoc)),
                                  ],
                                )
                              ],
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Hero(
                                  tag: "avatar_${currentDoc.id}",
                                  child: Container(
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color:
                                                Colors.white.withOpacity(0.8),
                                            width: 2),
                                        boxShadow: [
                                          BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.1),
                                              blurRadius: 15)
                                        ]),
                                    child: CircleAvatar(
                                      radius: 36,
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
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.blue))
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(currentDoc.name,
                                          style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF1A1F36),
                                              letterSpacing: -0.5),
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(Icons.business_rounded,
                                              size: 14,
                                              color: Colors.grey.shade600),
                                          const SizedBox(width: 6),
                                          Expanded(
                                              child: Text(
                                            currentDoc.hospital.isNotEmpty
                                                ? currentDoc.hospital
                                                : "Hospital not set",
                                            style: TextStyle(
                                                color: Colors.grey.shade800,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                            overflow: TextOverflow.ellipsis,
                                          )),
                                        ],
                                      ),
                                      if (currentDoc.address.isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 4.0),
                                          child: Row(
                                            children: [
                                              Icon(Icons.location_on_rounded,
                                                  size: 14,
                                                  color: Colors.grey.shade600),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                  child: Text(
                                                      currentDoc.address,
                                                      style: TextStyle(
                                                          color: Colors
                                                              .grey.shade700,
                                                          fontSize: 12),
                                                      overflow: TextOverflow
                                                          .ellipsis)),
                                            ],
                                          ),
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

                // BODY CONTENT
                Expanded(
                  child: _buildVisualAidsGrid(
                      context, state, currentCat, currentDoc),
                ),
              ],
            ),
          ),
        ],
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
            color: Colors.white.withOpacity(0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.5))),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildVisualAidsGrid(
      BuildContext context, AppState state, Category cat, Doctor doc) {
    if (doc.visualAids.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.4),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.5))),
                child: Icon(Icons.folder_off_rounded,
                    size: 50, color: Colors.grey.withOpacity(0.5))),
            const SizedBox(height: 20),
            Text("No presentations yet",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800)),
            Text("Create a new folder to get started",
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          ],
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
            index: index,
            child: HoverCard(
              onTap: () => Navigator.push(
                  context,
                  FadeRoute(
                      page: VisualAidDetailScreen(
                          category: cat, doctor: doc, visualAid: aid))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.folder_special_rounded,
                                    color: Colors.amber, size: 20)),
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_horiz_rounded,
                                  color: Colors.grey.shade600, size: 20),
                              onSelected: (val) {
                                if (val == 'delete')
                                  state.removeVisualAid(cat.id, doc.id, aid.id);
                              },
                              itemBuilder: (context) => [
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
