import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:gal/gal.dart';
import 'package:uuid/uuid.dart';
import '../services/camera_service.dart';
import '../services/inference_service.dart';
import '../services/telemetry_client.dart';
import '../services/outbox_queue.dart';
import '../services/detection_log_service.dart';
import '../models/event_envelope.dart';
import '../config/app_config.dart';
import 'settings_screen.dart';

class CameraPreviewScreen extends StatefulWidget {
  const CameraPreviewScreen({Key? key}) : super(key: key);

  @override
  State<CameraPreviewScreen> createState() => _CameraPreviewScreenState();
}

class _CameraPreviewScreenState extends State<CameraPreviewScreen> {
  final CameraService _cameraService = CameraService();
  final InferenceService _inferenceService = InferenceService();
  final DetectionLogService _detectionLog = DetectionLogService();
  final GlobalKey _previewBoundaryKey = GlobalKey();
  late OutboxQueue _outboxQueue;

  bool _isInitializing = true;
  bool _isProcessing = false;
  bool _isExiting = false;
  List<DetectionResult> _lastDetections = [];

  @override
  void initState() {
    super.initState();
    final telemetryClient = TelemetryClient();
    _outboxQueue = OutboxQueue(telemetryClient, _detectionLog);
    _initServices();
  }

  Future<void> _downloadLog() async {
    try {
      final path = await _detectionLog.exportToFile();
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Detection log saved'),
          content: SelectableText(path),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Log export failed: $e')));
      }
    }
  }

  Future<void> _initServices() async {
    await _cameraService.init();
    await _inferenceService.loadModel();
    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }
  }

  @override
  void dispose() {
    // Best-effort fallback for teardown paths that don't go through
    // _handleExit (e.g. hot restart) — can't be awaited here since
    // State.dispose() must stay synchronous.
    _cameraService.dispose();
    super.dispose();
  }

  // Camera image callbacks can still be in flight when the back button
  // destroys the Activity, and if they land after the FlutterJNI detaches
  // it's a fatal crash. Stop the camera and await disposal before letting
  // the app actually exit.
  Future<void> _handleExit() async {
    if (_isExiting) return;
    _isExiting = true;
    await _cameraService.dispose();
    if (mounted) {
      SystemNavigator.pop();
    }
  }

  Future<void> _captureAndProcess() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _lastDetections = [];
    });

    try {
      final file = await _cameraService.captureFrame();
      if (file != null) {
        final detections = await _inferenceService.detectVehicles(
          File(file.path),
          cameraId: AppConfig.cameraId,
        );

        setState(() {
          _lastDetections = detections;
        });

        // Send detections to backend via outbox
        for (final result in detections) {
          final envelope = EventEnvelope(
            eventType: 'VehicleDetected.v1',
            eventId: result.detection.eventId,
            idempotencyKey: const Uuid().v4(),
            producerId: AppConfig.producerId,
            correlationId: const Uuid().v4(),
            schemaVersion: 1,
            occurredAt: DateTime.now().toUtc().toIso8601String(),
            payload: base64Encode(result.detection.writeToBuffer()),
            contentType: 'application/x-protobuf',
          );
          await _detectionLog.logQueued(
            eventId: envelope.eventId,
            idempotencyKey: envelope.idempotencyKey,
            cameraId: result.detection.cameraId,
            vehicleType: result.detection.vehicleType.name,
            confidence: result.detection.confidence,
            occurredAt: envelope.occurredAt,
          );
          await _outboxQueue.enqueue(envelope);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Detected ${detections.length} vehicles')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }

    if (mounted && _lastDetections.isNotEmpty) {
      await _promptSaveImage();
    }
  }

  Future<void> _promptSaveImage() async {
    // Wait for the post-finally frame (boxes drawn, processing spinner gone)
    // to actually paint before asking — and before capturing it.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save image?'),
        content: const Text(
          'Do you want to save the image with the detected bounding boxes?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (shouldSave == true) {
      await _saveScreenshot();
    }
  }

  Future<void> _saveScreenshot() async {
    try {
      final boundary =
          _previewBoundaryKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      await Gal.putImageBytes(
        bytes,
        name: 'traffic_detection_${DateTime.now().millisecondsSinceEpoch}',
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Image saved to gallery')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final controller = _cameraService.controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Scaffold(body: Center(child: Text('Camera not available')));
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Traffic Analytics'),
          actions: [
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Download detection log',
              onPressed: _downloadLog,
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        body: OrientationBuilder(
          builder: (context, orientation) {
            final isPortrait = orientation == Orientation.portrait;
            return Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  key: _previewBoundaryKey,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller),
                      if (_lastDetections.isNotEmpty)
                        CustomPaint(painter: BoundingBoxPainter(_lastDetections)),
                    ],
                  ),
                ),
                if (_isProcessing)
                  const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                Positioned(
                  bottom: 30,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: FloatingActionButton(
                      onPressed: (_isProcessing || isPortrait)
                          ? null
                          : _captureAndProcess,
                      backgroundColor: _isProcessing || isPortrait
                          ? Colors.grey
                          : Colors.blue,
                      child: const Icon(Icons.camera_alt),
                    ),
                  ),
                ),
                if (isPortrait)
                  Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.screen_rotation,
                            color: Colors.white,
                            size: 64,
                          ),
                          SizedBox(height: 16),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              'Rotate your device to landscape for accurate vehicle detection',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class BoundingBoxPainter extends CustomPainter {
  final List<DetectionResult> detections;

  BoundingBoxPainter(this.detections);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // normalizedBox coordinates are fractions (0..1) of the captured image,
    // so scaling by the canvas size maps them onto the preview regardless of
    // the image's actual resolution or aspect ratio.
    for (final result in detections) {
      final det = result.detection;
      final norm = result.normalizedBox;
      final rect = Rect.fromLTRB(
        norm.left * size.width,
        norm.top * size.height,
        norm.right * size.width,
        norm.bottom * size.height,
      );
      canvas.drawRect(rect, paint);

      textPainter.text = TextSpan(
        text:
            '${det.vehicleType.name} ${(det.confidence * 100).toStringAsFixed(0)}%',
        style: const TextStyle(
          color: Colors.red,
          fontSize: 16,
          backgroundColor: Colors.white,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(rect.left, rect.top - 20));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
