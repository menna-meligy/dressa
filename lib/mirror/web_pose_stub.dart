import 'dart:typed_data';
import 'dart:ui';

import 'placement.dart';

/// A body found in an image, with the size of that image.
typedef TrackedPose = ({BodyPose pose, Size image});

/// Browser body tracking. Not available on this platform: phones use
/// [PoseTracker] with the camera stream instead.
abstract final class WebPose {
  static const supported = false;

  static Future<TrackedPose?> onImage(
    Uint8List rgba,
    int width,
    int height,
  ) async => null;

  static Stream<TrackedPose?> live() => const Stream.empty();

  static void stop() {}
}
