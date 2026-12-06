// Runs subject segmentation off the main thread, so the app keeps
// animating while a photo is processed. See segment.js.
importScripts('ort/ort.min.js');

const SIZE = 320;
let ready = null;

function session() {
  if (!ready) {
    ort.env.wasm.wasmPaths = new URL('ort/', self.location.href).href;
    ort.env.wasm.numThreads = 1;
    ready = ort.InferenceSession.create(
      new URL('models/u2netp.onnx', self.location.href).href,
      { executionProviders: ['wasm'] },
    );
    ready.catch(() => { ready = null; });
  }
  return ready;
}

async function segment(rgba, width, height) {
  const sess = await session();

  const full = new OffscreenCanvas(width, height);
  const fctx = full.getContext('2d', { willReadFrequently: true });
  fctx.putImageData(new ImageData(new Uint8ClampedArray(rgba), width, height), 0, 0);
  const small = new OffscreenCanvas(SIZE, SIZE);
  const sctx = small.getContext('2d', { willReadFrequently: true });
  sctx.drawImage(full, 0, 0, SIZE, SIZE);
  const px = sctx.getImageData(0, 0, SIZE, SIZE).data;

  // The model expects channels-first floats, scaled by the image's
  // brightest value and normalised with the usual ImageNet figures.
  let max = 1;
  for (let i = 0; i < px.length; i += 4) {
    max = Math.max(max, px[i], px[i + 1], px[i + 2]);
  }
  const n = SIZE * SIZE;
  const input = new Float32Array(3 * n);
  const mean = [0.485, 0.456, 0.406], std = [0.229, 0.224, 0.225];
  for (let i = 0; i < n; i++) {
    for (let c = 0; c < 3; c++) {
      input[c * n + i] = (px[i * 4 + c] / max - mean[c]) / std[c];
    }
  }

  const out = await sess.run({
    [sess.inputNames[0]]: new ort.Tensor('float32', input, [1, 3, SIZE, SIZE]),
  });
  const d = out[sess.outputNames[0]].data;
  let lo = Infinity, hi = -Infinity;
  for (let i = 0; i < n; i++) { lo = Math.min(lo, d[i]); hi = Math.max(hi, d[i]); }
  const range = hi - lo || 1;

  // Scale the mask back up to the photo's size, smoothly.
  const maskSmall = new ImageData(SIZE, SIZE);
  for (let i = 0; i < n; i++) {
    const v = Math.round(((d[i] - lo) / range) * 255);
    maskSmall.data[i * 4] = v;
    maskSmall.data[i * 4 + 1] = v;
    maskSmall.data[i * 4 + 2] = v;
    maskSmall.data[i * 4 + 3] = 255;
  }
  sctx.putImageData(maskSmall, 0, 0);
  fctx.imageSmoothingEnabled = true;
  fctx.imageSmoothingQuality = 'high';
  fctx.drawImage(small, 0, 0, width, height);
  const big = fctx.getImageData(0, 0, width, height).data;
  const mask = new Uint8Array(width * height);
  for (let i = 0; i < mask.length; i++) mask[i] = big[i * 4];
  return mask;
}

// --- What kind of clothing is it? -----------------------------------
// MobileNetV2 (Apache-2.0) trained on ImageNet, whose 1000 labels
// include jerseys, cardigans, jeans, gowns, trench coats, running shoes
// and so on. The app turns the label into type, warmth and dressiness.
const CLS = 224;
let classifier = null;
let labels = null;

function classifierSession() {
  if (!classifier) {
    ort.env.wasm.wasmPaths = new URL('ort/', self.location.href).href;
    ort.env.wasm.numThreads = 1;
    classifier = Promise.all([
      ort.InferenceSession.create(
        new URL('models/mobilenetv2.onnx', self.location.href).href,
        { executionProviders: ['wasm'] },
      ),
      fetch(new URL('models/imagenet_labels.txt', self.location.href))
        .then((r) => r.text())
        .then((t) => { labels = t.trim().split('\n').map((l) => l.split(' ')[0]); }),
    ]).then((r) => r[0]);
    classifier.catch(() => { classifier = null; });
  }
  return classifier;
}

// Returns "id:probability,..." for the ten likeliest labels.
async function classify(rgba, width, height) {
  const sess = await classifierSession();

  // Cut-outs have a transparent background; put them on white, centred,
  // keeping their shape.
  const src = new OffscreenCanvas(width, height);
  src.getContext('2d').putImageData(
    new ImageData(new Uint8ClampedArray(rgba), width, height), 0, 0);
  const box = new OffscreenCanvas(CLS, CLS);
  const ctx = box.getContext('2d', { willReadFrequently: true });
  ctx.fillStyle = '#fff';
  ctx.fillRect(0, 0, CLS, CLS);
  const scale = Math.min(CLS / width, CLS / height) * 0.92;
  const w = width * scale, h = height * scale;
  ctx.drawImage(src, (CLS - w) / 2, (CLS - h) / 2, w, h);
  const px = ctx.getImageData(0, 0, CLS, CLS).data;

  const n = CLS * CLS;
  const input = new Float32Array(3 * n);
  const mean = [0.485, 0.456, 0.406], std = [0.229, 0.224, 0.225];
  for (let i = 0; i < n; i++) {
    for (let c = 0; c < 3; c++) {
      input[c * n + i] = (px[i * 4 + c] / 255 - mean[c]) / std[c];
    }
  }
  const out = await sess.run({
    [sess.inputNames[0]]: new ort.Tensor('float32', input, [1, 3, CLS, CLS]),
  });
  const logits = out[sess.outputNames[0]].data;
  let max = -Infinity;
  for (const v of logits) max = Math.max(max, v);
  let sum = 0;
  const probs = Array.from(logits, (v) => { const e = Math.exp(v - max); sum += e; return e; });
  return probs
    .map((p, i) => [labels[i], p / sum])
    .sort((a, b) => b[1] - a[1])
    .slice(0, 10)
    .map(([id, p]) => id + ':' + p.toFixed(4))
    .join(',');
}

self.onmessage = async (e) => {
  const { id, type, rgba, width, height } = e.data;
  try {
    if (type === 'warm') {
      await Promise.all([session(), classifierSession()]);
      self.postMessage({ id, ok: true });
    } else if (type === 'classify') {
      self.postMessage({ id, ok: true, labels: await classify(rgba, width, height) });
    } else {
      const mask = await segment(rgba, width, height);
      self.postMessage({ id, ok: true, mask }, [mask.buffer]);
    }
  } catch (err) {
    self.postMessage({ id, ok: false, error: String(err && err.message || err) });
  }
};
