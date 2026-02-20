import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../services/ai_tracker_service.dart'; 

class RecordedPage extends StatelessWidget {
  const RecordedPage({super.key});

  Future<void> _pickVideoOnly(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final XFile? selectedVideo = await picker.pickVideo(
      source: ImageSource.gallery,
    );

    if (selectedVideo != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VideoPreviewScreen(videoFile: File(selectedVideo.path)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI VIDEO ANALYSIS")),
      body: Center(
        child: ElevatedButton.icon(
          onPressed: () => _pickVideoOnly(context),
          icon: const Icon(Icons.video_library),
          label: const Text("Select Video for YOLO Tracking"),
        ),
      ),
    );
  }
}

class VideoPreviewScreen extends StatefulWidget {
  final File videoFile;
  const VideoPreviewScreen({super.key, required this.videoFile});

  @override
  State<VideoPreviewScreen> createState() => _VideoPreviewScreenState();
}

class _VideoPreviewScreenState extends State<VideoPreviewScreen> {
  late VideoPlayerController _controller;
  final AiTrackerService _aiService = AiTrackerService();
  
  Uint8List? _processedFrame;
  bool _isAILoading = true;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    await _aiService.init(); // Initialize ONNX and OpenCV
    _controller = VideoPlayerController.file(widget.videoFile)
      ..initialize().then((_) {
        setState(() => _isAILoading = false);
        _controller.play();
        _controller.setLooping(true);
        _startAnalysisLoop();
      });
  }

  // Mimics your Python "While True" loop
  void _startAnalysisLoop() async {
    while (mounted && _controller.value.isInitialized) {
      if (_controller.value.isPlaying) {
        // 1. Get current frame bytes (Implementation depends on your frame-grabber)
        Uint8List? frameBytes = await _aiService.getCurrentFrame(_controller); 
        
        if (frameBytes != null) {
          // 2. Process frame (Track -> Blur -> Mask)
          // We use a simplified polygon list here for the demo
          final result = _aiService.processFrame(frameBytes, []); 
          
          setState(() {
            _processedFrame = result;
          });
        }
      }
      await Future.delayed(const Duration(milliseconds: 30)); // Aim for ~30 FPS
    }
  }

  void _handleTap(TapDownDetails details) {
    // Mimics cv.setMouseCallback
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset localPos = box.globalToLocal(details.globalPosition);
    
    _aiService.handleTap(localPos.dx.toInt(), localPos.dy.toInt());
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_aiService.isLocked ? "TARGET LOCKED" : "TARGET CLEARED"),
        duration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _aiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text("Pro-Precision Tracker")),
      body: _isAILoading 
        ? const Center(child: CircularProgressIndicator())
        : GestureDetector(
            onTapDown: _handleTap,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Show processed frame if available, else raw video
                  _processedFrame != null 
                    ? Image.memory(_processedFrame!, gaplessPlayback: true)
                    : AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: VideoPlayer(_controller),
                      ),
                  
                  // UI Overlay
                  if (_aiService.isLocked)
                    Positioned(
                      top: 20,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        color: Colors.red.withOpacity(0.7),
                        child: const Text("LOCKED", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
          ),
    );
  }
}