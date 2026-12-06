// On-device body tracking for the web build, so pieces in the Mirror
// follow the body in a photo or in the live camera.
//
// Uses MediaPipe's Pose Landmarker (Apache-2.0), the same model family
// ML Kit uses on phones. The library and model are served from this
// app's own files; frames never leave the browser. Nothing loads until
// the Mirror first asks for a pose.
import { PoseLandmarker, FilesetResolver } from './mediapipe/vision_bundle.mjs';

const made = {};

function landmarker(mode) {
  if (!made[mode]) {
    made[mode] = (async () => {
      const files = await FilesetResolver.forVisionTasks('mediapipe/wasm');
      return PoseLandmarker.createFromOptions(files, {
        baseOptions: { modelAssetPath: 'models/pose_landmarker_lite.task' },
        runningMode: mode,
        numPoses: 1,
      });
    })();
    made[mode].catch(() => { delete made[mode]; });
  }
  return made[mode];
}

// Landmark numbers: shoulders 11/12, hips 23/24, ankles 27/28, wrist 15.
const POINTS = [11, 12, 23, 24, 27, 28, 15];

// Packs one pose as [width, height, x, y, x, y, ...] for POINTS, in
// fractions of the image. A point the model can't see is NaN.
function pack(points, width, height, mirrored) {
  const out = new Float32Array(2 + POINTS.length * 2);
  out[0] = width;
  out[1] = height;
  POINTS.forEach((index, i) => {
    const p = points[index];
    const seen = p && (p.visibility === undefined || p.visibility > 0.5);
    out[2 + i * 2] = seen ? (mirrored ? 1 - p.x : p.x) : NaN;
    out[3 + i * 2] = seen ? p.y : NaN;
  });
  return out;
}

// One still image. rgba: Uint8Array of width*height*4.
window.appPoseImage = async function (rgba, width, height) {
  const lm = await landmarker('IMAGE');
  const image = new ImageData(new Uint8ClampedArray(rgba), width, height);
  const result = lm.detect(image);
  if (!result.landmarks || !result.landmarks.length) return null;
  return pack(result.landmarks[0], width, height, false);
};

let running = false;

function findVideo(root) {
  const direct = root.querySelector && root.querySelector('video');
  if (direct) return direct;
  for (const el of root.querySelectorAll ? root.querySelectorAll('*') : []) {
    if (el.shadowRoot) {
      const inner = findVideo(el.shadowRoot);
      if (inner) return inner;
    }
  }
  return null;
}

// Follows the body in the camera preview's <video>, calling
// window.appPoseHandler with a packed pose (or null) about 12 times a
// second, until appPoseStop is called.
window.appPoseStart = async function () {
  if (running) return true;
  const lm = await landmarker('VIDEO');
  running = true;
  let last = 0;

  const tick = () => {
    if (!running) return;
    const video = findVideo(document);
    const now = performance.now();
    if (video && video.videoWidth > 0 && now - last > 80) {
      last = now;
      try {
        const result = lm.detectForVideo(video, now);
        // The preview of a front camera is flipped like a mirror; flip
        // the points the same way so they land on the picture.
        const flipped = getComputedStyle(video).transform.startsWith('matrix(-1');
        const handler = window.appPoseHandler;
        if (typeof handler === 'function') {
          handler(result.landmarks && result.landmarks.length
            ? pack(result.landmarks[0], video.videoWidth, video.videoHeight, flipped)
            : null);
        }
      } catch (_) { /* skip this frame */ }
    }
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
  return true;
};

window.appPoseStop = function () { running = false; };
window.appPoseReady = true;
