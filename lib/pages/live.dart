import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

class LivePage extends StatefulWidget {
  const LivePage({super.key});

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  CameraController? _controller;
  bool _isShowingPreview = false;

  Future<void> _startCamera() async {
    // Force Portrait Mode
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    final cameras = await availableCameras();
    if (cameras.isNotEmpty) {
      _controller = CameraController(
        cameras[0],
        ResolutionPreset.max, // Set to max for full-screen clarity
        enableAudio: false,
      );

      await _controller!.initialize();
      if (!mounted) return;

      setState(() {
        _isShowingPreview = true;
      });
    }
  }

  Future<void> _stopCamera() async {
    if (_controller != null) {
      await _controller!.dispose();
      _controller = null;
    }
    setState(() {
      _isShowingPreview = false;
    });
    
    // Reset orientation settings when stopping if desired
    await SystemChrome.setPreferredOrientations([]);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get the size of the screen
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      // We use a Stack so the button can float on top of the full-screen video
      body: Stack(
        children: [
          // 1. FULL SCREEN PREVIEW
          if (_isShowingPreview && _controller != null && _controller!.value.isInitialized)
            SizedBox(
              width: size.width,
              height: size.height,
              child: FittedBox(
                fit: BoxFit.cover, // This makes the video fill the screen
                child: SizedBox(
                  width: size.width,
                  height: size.width * _controller!.value.aspectRatio,
                  child: CameraPreview(_controller!),
                ),
              ),
            )
          else
            const Center(
              child: Text(
                "Camera is Off",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),

          // 2. FLOATING TOGGLE BUTTON
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _isShowingPreview ? _stopCamera : _startCamera,
                    icon: Icon(_isShowingPreview ? Icons.videocam_off : Icons.videocam),
                    label: Text(_isShowingPreview ? "STOP" : "START LIVE PREVIEW"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isShowingPreview ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // 3. BACK BUTTON (Since it's full screen, we need a way to go back)
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}