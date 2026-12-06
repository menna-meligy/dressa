// The segmentation model runs in the browser build. Other platforms get
// a stub until their own on-device segmenter is wired in.
export 'segmenter_stub.dart' if (dart.library.js_interop) 'segmenter_web.dart';
