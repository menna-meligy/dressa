// Lets a photo be dragged onto the app or pasted into it, as well as
// chosen through the file picker. The app registers
// window.appPhotoHandler; this hands it the image's bytes.
(function () {
  async function deliver(file) {
    if (!file || !file.type || !file.type.startsWith('image/')) return false;
    if (typeof window.appPhotoHandler !== 'function') return false;
    window.appPhotoHandler(new Uint8Array(await file.arrayBuffer()));
    return true;
  }

  window.addEventListener('dragover', (e) => {
    if (e.dataTransfer && [...e.dataTransfer.types].includes('Files')) {
      e.preventDefault();
      e.dataTransfer.dropEffect = 'copy';
    }
  });

  window.addEventListener('drop', (e) => {
    const files = e.dataTransfer && e.dataTransfer.files;
    if (!files || !files.length) return;
    e.preventDefault();
    for (const f of files) {
      if (f.type.startsWith('image/')) { deliver(f); break; }
    }
  });

  window.addEventListener('paste', (e) => {
    const items = e.clipboardData && e.clipboardData.items;
    if (!items) return;
    for (const item of items) {
      if (item.kind === 'file' && item.type.startsWith('image/')) {
        e.preventDefault();
        deliver(item.getAsFile());
        break;
      }
    }
  });
})();
