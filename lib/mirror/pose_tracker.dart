import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'placement.dart';

/// Follows a body in the live camera feed, on the device, using ML Kit.
///
/// Phones only: body tracking has no web support, so [supported] is
/// false there and the mirror falls back to fixed positions that she
/// drags into place.
///
/// NOTE: this class talks to the phone's camera and ML Kit and could not
/// be run during development (no phone toolchain on the build machine).
/// The image-rotation handling follows ML Kit's documented recipe but
/// needs checking on a real iPhone and a real Android phone.
class PoseTracker {
  PoseTracker(this._controller);

  final CameraController _controller;
  final _detector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );
  final _poses = StreamController<BodyPose?>.broadcast();
  bool _busy = false;
  final _smoother = PoseSmoother();
  final _clock = Stopwatch()..start();

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// The camera image format ML Kit needs on this platform.
  static ImageFormatGroup get imageFormat =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? ImageFormatGroup.bgra8888
      : ImageFormatGroup.nv21;

  /// Smoothed body positions in fractions of the upright camera image,
  /// or null while no body is confidently in view.
  Stream<BodyPose?> get poses => _poses.stream;

  Future<void> start() => _controller.startImageStream(_onImage);

  Future<void> stop() async {
    if (_controller.value.isStreamingImages) {
      await _controller.stopImageStream();
    }
    await _detector.close();
    await _poses.close();
  }

  Future<void> _onImage(CameraImage image) async {
    // Frames arrive faster than detection runs; drop the ones in between
    // rather than queue them, so the overlay never lags behind the body.
    if (_busy || _poses.isClosed) return;
    _busy = true;
    try {
      final input = _toInput(image);
      if (input == null) return;
      final found = await _detector.processImage(input);
      if (_poses.isClosed) return;

      final rotation = input.metadata!.rotation;
      final sideways =
          rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final size = sideways
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());

      final pose = found.isEmpty ? null : _toBody(found.first, size);
      _poses.add(_smoother.add(pose, _clock.elapsed));
    } catch (_) {
      // A failed frame is skipped; the next one will try again.
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInput(CameraImage image) {
    final camera = _controller.description;
    final InputImageRotation? rotation;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    } else {
      // Android: combine how the sensor is mounted with how the phone is
      // being held. The app is portrait-only, so the device term is 0.
      rotation = InputImageRotationValue.fromRawValue(
        camera.sensorOrientation % 360,
      );
    }
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (rotation == null || format == null || image.planes.length != 1) {
      return null;
    }
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  BodyPose? _toBody(Pose pose, Size size) {
    final front =
        _controller.description.lensDirection == CameraLensDirection.front;

    Offset? at(PoseLandmarkType type, {double minLikelihood = 0.5}) {
      final l = pose.landmarks[type];
      if (l == null || l.likelihood < minLikelihood) return null;
      final x = l.x / size.width;
      // The front camera preview is shown mirrored, like a real mirror.
      return Offset(front ? 1 - x : x, l.y / size.height);
    }

    final ls = at(PoseLandmarkType.leftShoulder);
    final rs = at(PoseLandmarkType.rightShoulder);
    final lh = at(PoseLandmarkType.leftHip);
    final rh = at(PoseLandmarkType.rightHip);
    if (ls == null || rs == null || lh == null || rh == null) return null;

    return BodyPose(
      leftShoulder: ls,
      rightShoulder: rs,
      leftHip: lh,
      rightHip: rh,
      leftAnkle: at(PoseLandmarkType.leftAnkle),
      rightAnkle: at(PoseLandmarkType.rightAnkle),
      wrist: at(PoseLandmarkType.leftWrist),
    );
  }
}
