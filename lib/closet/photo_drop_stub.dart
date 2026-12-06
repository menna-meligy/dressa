import 'dart:typed_data';

/// Dropping and pasting photos is a browser feature; elsewhere this
/// does nothing.
void listenForDroppedPhotos(void Function(Uint8List bytes) onPhoto) {}

/// Whether photos can be dragged onto the app or pasted into it.
const canDropPhotos = false;
