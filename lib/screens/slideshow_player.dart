import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
import '../../utils.dart';

class SlideshowPlayer extends StatefulWidget {
  final VisualAid visualAid;
  final String doctorName;
  final double? latitude;
  final double? longitude;
  const SlideshowPlayer(
      {required this.visualAid,
      required this.doctorName,
      this.latitude,
      this.longitude,
      super.key});
  @override
  State<SlideshowPlayer> createState() => _SlideshowPlayerState();
}

class _SlideshowPlayerState extends State<SlideshowPlayer> {
  final CarouselSliderController _controller = CarouselSliderController();
  int _current = 0;
  late DateTime _startTime;
  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
  }

  void _finishPresentation() {
    final int duration = DateTime.now().difference(_startTime).inSeconds;

    // Local state for the dialog
    int rating = 0;
    bool promisedRx = false;
    final noteController = TextEditingController();

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return StatefulBuilder(builder: (context, setState) {
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Container(
                width: MediaQuery.of(context).size.width,
                constraints: const BoxConstraints(maxWidth: 500),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Visit Feedback",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),

                    // Rating
                    const Text("Doctor Interest Level",
                        style: TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => rating = index + 1),
                          icon: Icon(
                            index < rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 30,
                            color: Colors.amber,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),

                    // Prescription Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Promised Prescription?",
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        Transform.scale(
                          scale: 0.8,
                          child: Switch(
                            value: promisedRx,
                            activeColor: const Color(0xFF5B58EB),
                            onChanged: (val) =>
                                setState(() => promisedRx = val),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Notes
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: "Quick Notes / Follow-up",
                        labelStyle: const TextStyle(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B58EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          // Save Report
                          Provider.of<AppState>(context, listen: false)
                              .addReport(CallReport(
                            id: DateTime.now().toString(),
                            doctorName: widget.doctorName,
                            visualAidName: widget.visualAid.name,
                            durationSeconds: duration,
                            date: DateTime.now(),
                            latitude: widget.latitude,
                            longitude: widget.longitude,
                            rating: rating,
                            promisedPrescription: promisedRx,
                            feedbackNotes: noteController.text.trim(),
                          ));

                          // Close Dialog
                          Navigator.pop(context);
                          // Close Player
                          Navigator.pop(context);
                        },
                        child: const Text("Submit Report",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    )
                  ],
                ),
              ),
            );
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(
            child: CarouselSlider(
                carouselController: _controller,
                options: CarouselOptions(
                    height: MediaQuery.of(context).size.height,
                    viewportFraction: 1.0,
                    enableInfiniteScroll: false,
                    scrollPhysics: const BouncingScrollPhysics(),
                    onPageChanged: (index, reason) {
                      setState(() {
                        _current = index;
                      });
                    }),
                items: widget.visualAid.slidePaths.map((path) {
                  return Container(
                      width: MediaQuery.of(context).size.width,
                      child: InteractiveViewer(
                          minScale: 1.0,
                          maxScale: 4.0,
                          child: getUniversalImage(path, fit: BoxFit.contain)));
                }).toList())),
        Positioned(
            top: 40,
            right: 20,
            child: Container(
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 4)
                    ]),
                child: IconButton(
                    icon:
                        const Icon(Icons.close, color: Colors.white, size: 30),
                    onPressed: _finishPresentation))),
        Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black12, blurRadius: 5)
                    ]),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          iconSize: 24,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.arrow_circle_left_rounded,
                              color:
                                  _current > 0 ? Colors.white : Colors.white24),
                          onPressed: () => _controller.previousPage()),
                      const SizedBox(width: 12),
                      Text(widget.visualAid.slideNames[_current],
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                      const SizedBox(width: 12),
                      IconButton(
                          iconSize: 24,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(Icons.arrow_circle_right_rounded,
                              color: _current <
                                      widget.visualAid.slidePaths.length - 1
                                  ? Colors.white
                                  : Colors.white24),
                          onPressed: () => _controller.nextPage())
                    ]),
              ),
            ))
      ]),
    );
  }
}
