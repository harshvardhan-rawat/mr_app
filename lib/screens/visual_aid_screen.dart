import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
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
    if (aid.slidePaths.isNotEmpty) {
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
                    visualAid: aid,
                    doctorName: widget.doctor.name,
                    latitude: lat,
                    longitude: lng)));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Add some slides first!")));
    }
  }

  @override
  Widget build(BuildContext context) {
    var state = context.watch<AppState>();
    Category currentCat;
    Doctor currentDoc;
    VisualAid currentAid;
    try {
      currentCat =
          state.categories.firstWhere((c) => c.id == widget.category.id);
      currentDoc =
          currentCat.doctors.firstWhere((d) => d.id == widget.doctor.id);
      currentAid =
          currentDoc.visualAids.firstWhere((v) => v.id == widget.visualAid.id);
    } catch (e) {
      return const SizedBox();
    }

    return Scaffold(
      appBar: AppBar(title: Text(currentAid.name), actions: [
        IconButton(
            icon: const Icon(Icons.slideshow_rounded,
                size: 32, color: Colors.indigo),
            onPressed: () => _startPresentation(context, currentAid),
            tooltip: "Start Presentation"),
        const SizedBox(width: 12)
      ]),
      floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add_photo_alternate_rounded),
          label: const Text("Upload Slides"),
          onPressed: () {
            state.addSlide(
                widget.category.id, widget.doctor.id, widget.visualAid.id);
          }),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Manage Slides (${currentAid.slidePaths.length})",
                      style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.bold)),
                  const Text("Tap Name to Rename",
                      style: TextStyle(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                          fontSize: 12))
                ])),
        Expanded(
            child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1),
                itemCount: currentAid.slidePaths.length,
                itemBuilder: (context, index) {
                  return StaggeredItem(
                    index: index,
                    child: LongPressDraggable<int>(
                        data: index,
                        feedback: Opacity(
                            opacity: 0.7,
                            child: Material(
                                elevation: 4,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                    width: 100,
                                    height: 66,
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        image: DecorationImage(
                                            image: getUniversalImageProvider(
                                                currentAid.slidePaths[index]),
                                            fit: BoxFit.cover))))),
                        childWhenDragging: Container(
                            decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(8))),
                        child: DragTarget<int>(
                            onWillAccept: (data) => data != index,
                            onAccept: (draggedIndex) => state.swapSlides(
                                widget.category.id,
                                widget.doctor.id,
                                widget.visualAid.id,
                                draggedIndex,
                                index),
                            builder: (context, candidateData, rejectedData) {
                              return Column(
                                children: [
                                  Expanded(
                                    child: Stack(children: [
                                      Container(
                                          decoration: BoxDecoration(
                                              color: Colors.grey[200],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: candidateData.isNotEmpty
                                                  ? Border.all(
                                                      color: Colors.indigo,
                                                      width: 3)
                                                  : null,
                                              image: DecorationImage(
                                                  image:
                                                      getUniversalImageProvider(
                                                          currentAid.slidePaths[
                                                              index]),
                                                  fit: BoxFit.cover),
                                              boxShadow: const [
                                            BoxShadow(
                                                color: Colors.black12,
                                                blurRadius: 2,
                                                offset: Offset(0, 1))
                                          ])),
                                      Positioned(
                                          top: 2,
                                          right: 2,
                                          child: GestureDetector(
                                              onTap: () => state.removeSlide(
                                                  widget.category.id,
                                                  widget.doctor.id,
                                                  widget.visualAid.id,
                                                  index),
                                              child: Container(
                                                  padding:
                                                      const EdgeInsets.all(3),
                                                  decoration:
                                                      const BoxDecoration(
                                                          color: Colors.white,
                                                          shape:
                                                              BoxShape.circle),
                                                  child: const Icon(
                                                      Icons.close_rounded,
                                                      size: 14,
                                                      color: Colors.red))))
                                    ]),
                                  ),
                                  const SizedBox(height: 4),
                                  InkWell(
                                    onTap: () => showInputDialog(
                                        context,
                                        "Rename Slide",
                                        (val) => state.renameSlide(
                                            widget.category.id,
                                            widget.doctor.id,
                                            widget.visualAid.id,
                                            index,
                                            val),
                                        initialValue:
                                            currentAid.slideNames[index]),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius:
                                              BorderRadius.circular(4)),
                                      child: Text(currentAid.slideNames[index],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  )
                                ],
                              );
                            })),
                  );
                }))
      ]),
    );
  }
}
