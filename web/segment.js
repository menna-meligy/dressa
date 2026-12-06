// On-device subject segmentation for the web build.
//
// Runs the small U2Net model (u2netp, Apache-2.0) with ONNX Runtime Web
// (MIT) in a worker. Both are served from this app's own files, so
// photos never leave the browser. Nothing loads until first use.
(function () {
  let worker = null;
  let nextId = 1;
  const waiting = new Map();

  function call(message, transfer) {
    if (!worker) {
      worker = new Worker('segment_worker.js');
      worker.onmessage = (e) => {
        const w = waiting.get(e.data.id);
        if (!w) return;
        waiting.delete(e.data.id);
        e.data.ok ? w.resolve(e.data) : w.reject(new Error(e.data.error));
      };
      worker.onerror = (e) => {
        for (const w of waiting.values()) w.reject(new Error(e.message));
        waiting.clear();
        worker = null;
      };
    }
    return new Promise((resolve, reject) => {
      const id = nextId++;
      waiting.set(id, { resolve, reject });
      worker.postMessage({ id, ...message }, transfer || []);
    });
  }

  // Starts loading the model so the first photo doesn't wait for it.
  window.appSegmentWarmUp = () =>
    call({ type: 'warm' }).then(() => true, () => false);

  // rgba: Uint8Array of width*height*4. Resolves to a Uint8Array of
  // width*height: 0 is background, 255 is subject.
  window.appSegment = async function (rgba, width, height) {
    const copy = new Uint8Array(rgba);
    const r = await call({ type: 'segment', rgba: copy, width, height }, [copy.buffer]);
    return r.mask;
  };

  // rgba: Uint8Array of width*height*4. Resolves to the ten likeliest
  // ImageNet labels as "id:probability,...".
  window.appClassify = async function (rgba, width, height) {
    const copy = new Uint8Array(rgba);
    const r = await call({ type: 'classify', rgba: copy, width, height }, [copy.buffer]);
    return r.labels;
  };
})();
