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
    Provider.of<AppState>(context, listen: false).addReport(
        widget.doctorName, widget.visualAid.name, duration,
        lat: widget.latitude, lng: widget.longitude);
    Navigator.pop(context);

    showDialog(
        context: context,
        builder: (c) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 800),
                  tween: Tween(begin: 0.0, end: 1.0),
                  curve: Curves.elasticOut,
                  builder: (context, val, child) {
                    return Transform.scale(
                      scale: val,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                  color: Color(0xFFE8F5E9),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.check_rounded,
                                  color: Color(0xFF2E7D32), size: 40),
                            ),
                            const SizedBox(height: 16),
                            const Text("Report Saved!",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 20)),
                            const SizedBox(height: 8),
                            const Text("Great job on your presentation.",
                                style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    );
                  }),
            ));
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
            child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: _finishPresentation)),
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
