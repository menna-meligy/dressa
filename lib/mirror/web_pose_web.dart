import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui';

import 'placement.dart';

@JS('appPoseImage')
external JSPromise<JSFloat32Array?> _poseImage(
  JSUint8Array rgba,
  int width,
  int height,
);

@JS('appPoseStart')
external JSPromise<JSBoolean> _start();

@JS('appPoseStop')
external void _stop();

@JS('appPoseHandler')
external set _handler(JSFunction? f);

/// A body found in an image, with the size of that image.
typedef TrackedPose = ({BodyPose pose, Size image});

/// Reads a pose packed by web/pose.js: width, height, then x and y for
/// shoulders, hips, ankles and one wrist, with NaN for unseen points.
/// Null unless both shoulders and both hips were seen.
TrackedPose? unpackPose(Float32List v) {
  if (v.length < 16) return null;
  Offset? at(int i) {
    final x = v[2 + i * 2], y = v[3 + i * 2];
    return x.isNaN || y.isNaN ? null : Offset(x, y);
  }

  final ls = at(0), rs = at(1), lh = at(2), rh = at(3);
  if (ls == null || rs == null || lh == null || rh == null) return null;
  return (
    pose: BodyPose(
      leftShoulder: ls,
      rightShoulder: rs,
      leftHip: lh,
      rightHip: rh,
      leftAnkle: at(4),
      rightAnkle: at(5),
      wrist: at(6),
    ),
    image: Size(v[0], v[1]),
  );
}

/// Body tracking in the browser, through MediaPipe (see web/pose.js).
abstract final class WebPose {
  static const supported = true;

  /// The body in one still image, or null if none is clearly visible.
  static Future<TrackedPose?> onImage(
    Uint8List rgba,
    int width,
    int height,
  ) async {
    try {
      final packed = await _poseImage(rgba.toJS, width, height).toDart;
      return packed == null ? null : unpackPose(packed.toDart);
    } catch (_) {
      return null;
    }
  }

  /// Bodies seen in the live camera preview, a dozen times a second,
  /// with null while nobody is in view. Ends when [stop] is called.
  static Stream<TrackedPose?> live() {
    late final StreamController<TrackedPose?> out;
    out = StreamController<TrackedPose?>(
      onListen: () async {
        _handler = ((JSFloat32Array? packed) {
          if (out.isClosed) return;
          out.add(packed == null ? null : unpackPose(packed.toDart));
        }).toJS;
        try {
          await _start().toDart;
        } catch (_) {
          await out.close();
        }
      },
      onCancel: stop,
    );
    return out.stream;
  }

  static void stop() {
    try {
      _stop();
    } catch (_) {}
    _handler = null;
  }
}
