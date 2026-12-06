import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/data_models.dart';
import '../../providers/doctors_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../utils.dart';
import 'slideshow_player.dart';

class VisualAidListScreen extends StatefulWidget {
  final Category category;
  final Doctor doctor;
  const VisualAidListScreen(
      {required this.category, required this.doctor, super.key});
  @override
  State<VisualAidListScreen> createState() => _VisualAidListScreenState();
}

class _VisualAidListScreenState extends State<VisualAidListScreen> {
  @override
  Widget build(BuildContext context) {
    return Container();
  }
}

class VisualAidDetailScreen extends StatefulWidget {
  final Category category;
  final Doctor doctor;
  final VisualAid visualAid;
  const VisualAidDetailScreen(
      {required this.category,
      required this.doctor,
      required this.visualAid,
      super.key});
  @override
  State<VisualAidDetailScreen> createState() => _VisualAidDetailScreenState();
}

class _VisualAidDetailScreenState extends State<VisualAidDetailScreen> {
  void _startPresentation(BuildContext context, VisualAid aid) async {
    if (aid.slidePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Add some slides first!")));
      return;
    }

    // Show slide selection dialog
    final List<int>? selectedIndices = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => _SlideSelectionDialog(visualAid: aid),
    );

    if (selectedIndices == null || selectedIndices.isEmpty) return;

    // Filter slides based on selection
    final filteredPaths = <String>[];
    final filteredNames = <String>[];
    for (int i in selectedIndices) {
      filteredPaths.add(aid.slidePaths[i]);
      filteredNames.add(aid.slideNames[i]);
    }

    final filteredAid = VisualAid(
      id: aid.id,
      name: aid.name,
      slidePaths: filteredPaths,
      slideNames: filteredNames,
    );

    // Show loading and get location
    if (!context.mounted) return;
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(
            child: CircularProgressIndicator(color: Colors.white)));

    double? lat, lng;
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        lat = position.latitude;
        lng = position.longitude;
      }
    } catch (e) {
      debugPrint("Loc error: $e");
    }

    if (context.mounted) {
      Navigator.pop(context);
      Navigator.push(
          context,
          FadeRoute(
              page: SlideshowPlayer(
                  visualAid: filteredAid,
                  doctorId: widget.doctor.id,
                  doctorName: widget.doctor.name,
                  latitude: lat,
                  longitude: lng)));
    }
  }

  void _showImagePreview(BuildContext context, String imagePath) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(color: Colors.transparent),
              ),
            ),
            InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 4.0,
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Image(
                  image: getUniversalImageProvider(imagePath,
                      width: 2560, height: 2560),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var doctorsProvider = context.watch<DoctorsProvider>();
    Category currentCat;
    Doctor currentDoc;
    VisualAid currentAid;
    try {
      currentCat = doctorsProvider.categories
          .firstWhere((c) => c.id == widget.category.id);
      currentDoc =
          currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id);
      currentAid =
          currentDoc.visualAids.firstWhere((v) => v.id == widget.visualAid.id);
    } catch (e) {
      return const SizedBox();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(currentAid.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: MeshGradientBackground()),
          SafeArea(
            child: LayoutBuilder(builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 1000;
              final margin = isCompact ? 20.0 : 32.0;
              return Column(children: [
                StaggeredItem(
                  index: 0,
                  child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: margin, vertical: 16),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 12.0),
                              child: Text(
                                  "Manage Slides (${currentAid.slidePaths.length})",
                                  style: TextStyle(
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                InkWell(
                                  onTap: () =>
                                      _startPresentation(context, currentAid),
                                  borderRadius: BorderRadius.circular(30),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 10),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF5B58EB),
                                          Color(0xFF7B78FF)
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF5B58EB)
                                              .withValues(alpha: 0.4),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        )
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.play_circle_fill_rounded,
                                            color: Colors.white, size: 20),
                                        SizedBox(width: 8),
                                        Text(
                                          "Start Presentation",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text("Tap Name to Rename",
                                    style: TextStyle(
                                        color: Color(0xFF5B58EB),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11))
                              ],
                            )
                          ])),
                ),
                Expanded(
                  child: Container(
                    margin:
                        EdgeInsets.symmetric(horizontal: margin, vertical: 0),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10))
                      ],
                    ),
                    child: Stack(
                      children: [
                        GridView.builder(
                            padding: const EdgeInsets.only(
                                bottom: 80), // Space for FAB
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 5,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 24,
                                    childAspectRatio: 1.2),
                            itemCount: currentAid.slidePaths.length,
                            itemBuilder: (context, index) {
                              return StaggeredItem(
                                index: index + 1,
                                child: LongPressDraggable<int>(
                                    data: index,
                                    feedback: Opacity(
                                        opacity: 0.7,
                                        child: Material(
                                            elevation: 8,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              child: Image(
                                                image:
                                                    getUniversalImageProvider(
                                                        currentAid
                                                            .slidePaths[index]),
                                                width: 140,
                                                height: 100,
                                                fit: BoxFit.cover,
                                              ),
                                            ))),
                                    childWhenDragging: Container(
                                        decoration: BoxDecoration(
                                            color: Colors.grey[300],
                                            borderRadius:
                                                BorderRadius.circular(16))),
                                    child: DragTarget<int>(
                                        onWillAcceptWithDetails: (details) =>
                                            details.data != index,
                                        onAcceptWithDetails: (details) =>
                                            doctorsProvider.swapSlides(
                                                widget.category.id,
                                                widget.doctor.id,
                                                widget.visualAid.id,
                                                details.data,
                                                index),
                                        builder: (context, candidateData,
                                            rejectedData) {
                                          return Column(
                                            children: [
                                              Expanded(
                                                child: Stack(children: [
                                                  GestureDetector(
                                                      onTap: () =>
                                                          _showImagePreview(
                                                              context,
                                                              currentAid.slidePaths[
                                                                  index]),
                                                      child: Container(
                                                          decoration: BoxDecoration(
                                                              color:
                                                                  Colors.white,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                      16),
                                                              border: candidateData
                                                                      .isNotEmpty
                                                                  ? Border.all(
                                                                      color: const Color(
                                                                          0xFF5B58EB),
                                                                      width: 3)
                                                                  : Border.all(
                                                                      color: Colors
                                                                          .white,
                                                                      width: 2),
                                                              image: DecorationImage(
                                                                  image:
                                                                      getUniversalImageProvider(currentAid.slidePaths[index]),
                                                                  fit: BoxFit.fill),
                                                              boxShadow: [
                                                            BoxShadow(
                                                                color: Colors
                                                                    .black
                                                                    .withValues(
                                                                        alpha:
                                                                            0.1),
                                                                blurRadius: 10,
                                                                offset:
                                                                    const Offset(
                                                                        0, 4))
                                                          ]))),
                                                  Positioned(
                                                      top: 6,
                                                      right: 6,
                                                      child: GestureDetector(
                                                          onTap: () =>
                                                              showDialog(
                                                                  context:
                                                                      context,
                                                                  builder: (ctx) =>
                                                                      AlertDialog(
                                                                        title: const Text(
                                                                            "Delete Slide?"),
                                                                        content:
                                                                            Text("Are you sure you want to delete \"${currentAid.slideNames[index]}\"?"),
                                                                        actions: [
                                                                          TextButton(
                                                                              onPressed: () => Navigator.pop(ctx),
                                                                              child: const Text("Cancel")),
                                                                          TextButton(
                                                                              onPressed: () {
                                                                                doctorsProvider.removeSlide(widget.category.id, widget.doctor.id, widget.visualAid.id, index);
                                                                                Navigator.pop(ctx);
                                                                              },
                                                                              child: const Text("Delete", style: TextStyle(color: Colors.red))),
                                                                        ],
                                                                      )),
                                                          child: Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .all(4),
                                                              decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .white
                                                                      .withValues(
                                                                          alpha: 0.9),
                                                                  shape: BoxShape.circle,
                                                                  boxShadow: [
                                                                    BoxShadow(
                                                                        color: Colors
                                                                            .black
                                                                            .withValues(alpha: 0.1),
                                                                        blurRadius: 4)
                                                                  ]),
                                                              child: const Icon(
                                                                  Icons
                                                                      .close_rounded,
                                                                  size: 16,
                                                                  color: Colors
                                                                      .red))))
                                                ]),
                                              ),
                                              const SizedBox(height: 8),
                                              InkWell(
                                                onTap: () => showInputDialog(
                                                    context,
                                                    "Rename Slide",
                                                    (val) => doctorsProvider
                                                        .renameSlide(
                                                            widget.category.id,
                                                            widget.doctor.id,
                                                            widget.visualAid.id,
                                                            index,
                                                            val),
                                                    initialValue: currentAid
                                                        .slideNames[index]),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                                  decoration: BoxDecoration(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.6),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8)),
                                                  child: Text(
                                                      currentAid
                                                          .slideNames[index],
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Colors
                                                              .grey.shade800)),
                                                ),
                                              )
                                            ],
                                          );
                                        })),
                              );
                            }),
                        if (View.of(context).viewInsets.bottom == 0)
                          Positioned(
                            bottom: 20,
                            right: 20,
                            child: StaggeredItem(
                              index: 2,
                              child: GradientFloatingActionButton(
                                icon: Icons.cloud_upload_rounded,
                                label: "Upload Slides",
                                onPressed: () {
                                  doctorsProvider.addSlide(
                                      context,
                                      widget.category.id,
                                      widget.doctor.id,
                                      widget.visualAid.id);
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ]);
            }),
          ),
        ],
      ),
    );
  }
}

/// Dialog for selecting which slides to present
class _SlideSelectionDialog extends StatefulWidget {
  final VisualAid visualAid;
  const _SlideSelectionDialog({required this.visualAid});

  @override
  State<_SlideSelectionDialog> createState() => _SlideSelectionDialogState();
}

class _SlideSelectionDialogState extends State<_SlideSelectionDialog> {
  late List<bool> _selected;
  bool _allSelected = true;

  @override
  void initState() {
    super.initState();
    _selected = List.generate(widget.visualAid.slidePaths.length, (_) => true);
  }

  void _toggleAll(bool? value) {
    setState(() {
      _allSelected = value ?? false;
      _selected = List.generate(_selected.length, (_) => _allSelected);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Select Slides to Present",
          style: TextStyle(fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            CheckboxListTile(
              title: const Text("Select All",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              value: _allSelected,
              onChanged: _toggleAll,
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: widget.visualAid.slidePaths.length,
                itemBuilder: (ctx, index) {
                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 80,
                        height: 50,
                        child: getUniversalImage(
                            widget.visualAid.slidePaths[index],
                            fit: BoxFit.cover),
                      ),
                    ),
                    title: Text(
                      widget.visualAid.slideNames[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text("Slide ${index + 1}",
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 12)),
                    trailing: Checkbox(
                      value: _selected[index],
                      onChanged: (val) {
                        setState(() {
                          _selected[index] = val ?? false;
                          _allSelected = _selected.every((s) => s);
                        });
                      },
                    ),
                    onTap: () {
                      setState(() {
                        _selected[index] = !_selected[index];
                        _allSelected = _selected.every((s) => s);
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () {
            List<int> indices = [];
            for (int i = 0; i < _selected.length; i++) {
              if (_selected[i]) indices.add(i);
            }
            Navigator.pop(context, indices);
          },
          child: const Text("Start Presentation"),
        ),
      ],
    );
  }
}
