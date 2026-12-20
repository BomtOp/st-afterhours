import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

final _picker = ImagePicker();

/// Opens the camera (a file picker on desktop web) and returns a JPEG, or
/// null if cancelled or there's no camera.
Future<Uint8List?> takePhoto() async {
  try {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 72,
      preferredCameraDevice: CameraDevice.rear,
    );
    return f == null ? null : await f.readAsBytes();
  } catch (e) {
    debugPrint('camera: $e');
    return null;
  }
}
