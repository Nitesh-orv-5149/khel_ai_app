import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;
import 'package:onnxruntime/onnxruntime.dart';

class AiTrackerService {
  OrtSession? _session;
  Point<double>? lastPos; // last_pos
  bool isLocked = false;  // locked
  final double smooth = 0.7; // SMOOTH
  final double maxDist = 120.0; // MAX_DIST

  Future<void> init() async {
    OrtEnv.instance;
    final modelBytes = await rootBundle.load('assets/yolo26l-seg-opt.onnx');
    _session = OrtSession.fromBuffer(
      modelBytes.buffer.asUint8List(),
      OrtSessionOptions(),
    );
  }

  // REWRITE OF YOUR MASK/BLUR LOOP
  Uint8List processFrame(Uint8List frameBytes, List<List<Point<int>>> polygons) {
    final mat = cv.imdecode(frameBytes, cv.IMREAD_COLOR);

    cv.Mat display = mat.clone();

    if (isLocked && lastPos != null) {
      final mask = cv.Mat.zeros(mat.rows, mat.cols, cv.MatType.CV_8UC1);

      for (var polyPoints in polygons) {
        final points = polyPoints
            .map((p) => cv.Point(p.x, p.y))
            .toList();

        cv.fillPoly(
          mask,
          cv.VecVecPoint.fromList([points]),
          cv.Scalar.all(255),
        );
      }

      final blurred = cv.gaussianBlur(mat, (15, 15), 0);

      final m3 = cv.cvtColor(mask, cv.COLOR_GRAY2BGR);
      final invM3 = cv.bitwiseNOT(m3);

      final fg = cv.bitwiseAND(mat, m3);
      final bg = cv.bitwiseAND(blurred, invM3);

      display = cv.add(fg, bg);
    }

    final (_, encoded) = cv.imencode(".jpg", display);
    return encoded;
  }

  // REWRITE OF YOUR CENTROID TRACKER
  void updateTracking(List<Point<double>> detections) {
    if (!isLocked || lastPos == null || detections.isEmpty) return;

    Point<double>? best;
    double bestD = double.infinity;

    for (var centroid in detections) {
      double d = sqrt(
        pow(lastPos!.x - centroid.x, 2) +
        pow(lastPos!.y - centroid.y, 2),
      );

      if (d < bestD && d < maxDist) {
        bestD = d;
        best = centroid;
      }
    }

    if (best != null) {
      lastPos = Point(
        (smooth * lastPos!.x) + (1 - smooth) * best.x,
        (smooth * lastPos!.y) + (1 - smooth) * best.y,
      );
    }
  }

  // ===== FIXED HANDLE TAP =====
  void handleTap(int x, int y) {
    for (var obj in currentTracks) {
      // convert polygon -> List<cv.Point>
      final points = obj.poly
          .map((p) => cv.Point(p.x, p.y))
          .toList();

      final vecPoly = cv.VecPoint.fromList(points);

      final inside =
          cv.pointPolygonTest(vecPoly, cv.Point(x, y), false) >= 0;

      vecPoly.dispose();

      if (inside) {
        lastPos = obj.centroid;
        isLocked = true;
        return;
      }
    }

    isLocked = false;
    lastPos = null;
  }

  // ===== FIXED CURRENT FRAME PLACEHOLDER =====
  Future<Uint8List?> getCurrentFrame(VideoPlayerController controller) async {
    // VideoPlayer does NOT expose raw frame bytes.
    // Proper solution requires texture capture / ffmpeg / platform channel.
    if (!controller.value.isInitialized) return null;

    // Safe empty return instead of invalid logic
    return null;
  }

  // ===== ADDED DISPOSE =====
  void dispose() {
    _session?.release();
    _session = null;
  }
}