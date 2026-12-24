import 'package:camera/camera.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];

  Future<void> init() async {
    _cameras = await availableCameras();
    if (_cameras.isNotEmpty) {
      _controller = CameraController(
        _cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _controller!.initialize();
    }
  }

  CameraController? get controller => _controller;

  Future<XFile?> captureFrame() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return null;
    }
    try {
      return await _controller!.takePicture();
    } catch (e) {
      print('Error capturing frame: $e');
      return null;
    }
  }

  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
