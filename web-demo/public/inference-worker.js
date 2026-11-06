// Classic worker: the published TensorFlow runtime uses importScripts.
// Application modules are imported dynamically; no photos leave this worker.
let runtimePromise;
let contract;
let inFlight = false;

async function loadModel(id) {
  if (!runtimePromise) {
    runtimePromise = (async () => {
      contract = await import('./model-contract.js');
      const cdn = 'https://cdn.jsdelivr.net/npm/';
      self.postMessage({ id, type: 'status', message: 'Loading the browser engine…' });
      importScripts(`${cdn}@tensorflow/tfjs-core@${contract.RUNTIME_VERSIONS.tfjs}/dist/tf-core.min.js`);
      importScripts(`${cdn}@tensorflow/tfjs-backend-cpu@${contract.RUNTIME_VERSIONS.tfjs}/dist/tf-backend-cpu.min.js`);
      importScripts(`${cdn}@tensorflow/tfjs-tflite@${contract.RUNTIME_VERSIONS.tflite}/dist/tf-tflite.min.js`);
      await self.tf.setBackend('cpu');
      await self.tf.ready();
      self.tflite.setWasmPath(`${cdn}@tensorflow/tfjs-tflite@${contract.RUNTIME_VERSIONS.tflite}/wasm/`);
      self.postMessage({ id, type: 'status', message: 'Downloading and checking the model…' });
      const response = await fetch(new URL('./assets/model.tflite', self.location.href), { signal: AbortSignal.timeout(30000) });
      if (!response.ok) throw new Error('The model download failed.');
      const bytes = await response.arrayBuffer();
      const digest = await crypto.subtle.digest('SHA-256', bytes);
      const hex = Array.from(new Uint8Array(digest), (v) => v.toString(16).padStart(2, '0')).join('');
      if (hex !== contract.MODEL_SHA256) throw new Error('The model integrity check failed.');
      const model = await self.tflite.loadTFLiteModel(bytes, { numThreads: 1 });
      const input = model.inputs[0], output = model.outputs[0];
      if (model.inputs.length !== 1 || model.outputs.length !== 1 || input.dtype !== 'float32'
          || input.shape.length !== 4 || input.shape[0] !== 1 || input.shape[3] !== 3
          || input.shape[1] <= 0 || input.shape[2] <= 0 || input.shape[1] > 1024 || input.shape[2] > 1024
          || output.dtype !== 'float32' || output.shape.length !== 2 || output.shape[0] !== 1 || output.shape[1] !== 3) {
        model.dispose(); throw new Error('The model has an unsupported input or output.');
      }
      return model;
    })().catch((error) => { runtimePromise = undefined; throw error; });
  }
  return runtimePromise;
}

self.onmessage = async ({ data }) => {
  if (inFlight) return;
  inFlight = true;
  let input, output;
  try {
    const model = await loadModel(data.id);
    self.postMessage({ id: data.id, type: 'status', message: 'Taking a closer look…' });
    const start = performance.now();
    const [, height, width] = model.inputs[0].shape;
    const pixels = contract.preparePixels(new Uint8ClampedArray(data.pixels), data.width, data.height, width, height);
    input = self.tf.tensor(pixels, [1, height, width, 3], 'float32');
    output = model.predict(input);
    if (!output || typeof output.data !== 'function') throw new Error('Unexpected model output.');
    const prediction = contract.rankScores(await output.data());
    self.postMessage({ id: data.id, type: 'result', prediction, elapsedMs: Math.round(performance.now() - start) });
  } catch (error) {
    self.postMessage({ id: data.id, type: 'error', message: error instanceof Error ? error.message : 'Prediction failed.' });
  } finally {
    input?.dispose();
    if (output) self.tf.dispose(output);
    inFlight = false;
  }
};
