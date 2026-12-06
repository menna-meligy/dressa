import 'dart:js_interop';
import 'dart:typed_data';

@JS('appPhotoHandler')
external set _handler(JSFunction? f);

/// Calls [onPhoto] with the bytes of any image dragged onto the app or
/// pasted into it (see web/drop.js).
void listenForDroppedPhotos(void Function(Uint8List bytes) onPhoto) {
  _handler = ((JSUint8Array bytes) => onPhoto(bytes.toDart)).toJS;
}

/// Whether photos can be dragged onto the app or pasted into it.
const canDropPhotos = true;
