import 'dart:io';
import 'dart:ui';
import 'package:uuid/uuid.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import '../generated/contracts.pb.dart';

/// A detection paired with its bounding box normalized to [0, 1] relative to
/// the captured image, so it can be scaled to any on-screen canvas size.
class DetectionResult {
  final VehicleDetection detection;
  final Rect normalizedBox;

  DetectionResult(this.detection, this.normalizedBox);
}

class InferenceService {
  late final YOLO _yolo;

  static const double confThreshold = 0.5;

  // Standard COCO class labels for vehicle classes.
  static const Map<String, VehicleType> _classMap = {
    'car': VehicleType.VEHICLE_TYPE_CAR,
    'motorcycle': VehicleType.VEHICLE_TYPE_MOTORCYCLE,
    'bus': VehicleType.VEHICLE_TYPE_BUS,
    'truck': VehicleType.VEHICLE_TYPE_TRUCK,
  };

  Future<void> loadModel() async {
    _yolo = YOLO(modelPath: 'assets/yolov8n.tflite', task: YOLOTask.detect);
    await _yolo.predictorInstance(); // Pre-warm the instance
  }

  Future<List<DetectionResult>> detectVehicles(
    File capturedImage, {
    required String cameraId,
  }) async {
    final imageBytes = await capturedImage.readAsBytes();
    final resultsMap = await _yolo.predict(imageBytes);

    final detections = resultsMap['detections'] as List<dynamic>? ?? [];
    final now = Timestamp.fromDateTime(DateTime.now().toUtc());

    return detections
        .map(_toRawDetection)
        .where((d) => d.confidence >= confThreshold && _classMap.containsKey(d.label))
        .map((d) => DetectionResult(
              VehicleDetection()
                ..eventId = const Uuid().v4()
                ..cameraId = cameraId
                ..timestamp = now
                ..vehicleType = _classMap[d.label]!
                ..confidence = d.confidence
                ..boundingBox = (BoundingBox()
                  ..x = d.x.round()
                  ..y = d.y.round()
                  ..width = d.width.round()
                  ..height = d.height.round())
                ..tripwireId = '',
              d.normalizedBox,
            ))
        .toList();
  }

  _RawDetection _toRawDetection(dynamic result) {
    final map = result as Map<dynamic, dynamic>;
    final label = map['className'] as String;
    final confidence = (map['confidence'] as num).toDouble();
    final bbox = map['boundingBox'] as Map<dynamic, dynamic>;
    final normBox = map['normalizedBox'] as Map<dynamic, dynamic>;

    final left = (bbox['left'] as num).toDouble();
    final top = (bbox['top'] as num).toDouble();
    final right = (bbox['right'] as num).toDouble();
    final bottom = (bbox['bottom'] as num).toDouble();

    final normLeft = (normBox['left'] as num).toDouble();
    final normTop = (normBox['top'] as num).toDouble();
    final normRight = (normBox['right'] as num).toDouble();
    final normBottom = (normBox['bottom'] as num).toDouble();

    return _RawDetection(
      label,
      confidence,
      left, // x
      top,  // y
      right - left, // width
      bottom - top, // height
      Rect.fromLTRB(normLeft, normTop, normRight, normBottom),
    );
  }
}

class _RawDetection {
  final String label;
  final double confidence, x, y, width, height;
  final Rect normalizedBox;
  _RawDetection(this.label, this.confidence, this.x, this.y, this.width, this.height, this.normalizedBox);
}
