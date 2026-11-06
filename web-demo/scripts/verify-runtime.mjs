// Executes the actual worker and published WebAssembly runtime in a Node VM.
// This is an engine smoke test, not browser QA or an accuracy measurement.
import vm from 'node:vm';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { webcrypto } from 'node:crypto';
import { RUNTIME_VERSIONS } from '../public/model-contract.js';

const project = fileURLToPath(new URL('../', import.meta.url));
const cache = path.join(project, '.cache/runtime');
await mkdir(cache, { recursive: true });
const cdn = 'https://cdn.jsdelivr.net/npm/';
const tfliteBase = `${cdn}@tensorflow/tfjs-tflite@${RUNTIME_VERSIONS.tflite}/dist/`;
const distribution = await (await fetch(`https://data.jsdelivr.com/v1/package/npm/@tensorflow/tfjs-tflite@${RUNTIME_VERSIONS.tflite}/flat`)).json();
const urls = [
  `${cdn}@tensorflow/tfjs-core@${RUNTIME_VERSIONS.tfjs}/dist/tf-core.min.js`,
  `${cdn}@tensorflow/tfjs-backend-cpu@${RUNTIME_VERSIONS.tfjs}/dist/tf-backend-cpu.min.js`,
  `${tfliteBase}tf-tflite.min.js`,
  ...distribution.files.filter((f) => /^\/wasm\/tflite_web_api_cc.*\.(js|wasm)$/.test(f.name)).map((f) => `${cdn}@tensorflow/tfjs-tflite@${RUNTIME_VERSIONS.tflite}${f.name}`),
];
const paths = new Map();
for (const url of urls) {
  const filename = path.join(cache, new URL(url).pathname.split('/').slice(-2).join('-'));
  paths.set(url, filename);
  try { await readFile(filename); }
  catch {
    const response = await fetch(url, { signal: AbortSignal.timeout(60000) });
    if (!response.ok) throw new Error(`Runtime download failed: ${response.status} ${url}`);
    await writeFile(filename, Buffer.from(await response.arrayBuffer()));
  }
}

let context;
let finish;
let reject;
const finished = new Promise((resolve, fail) => { finish = resolve; reject = fail; });
const sandbox = {
  console, URL, Blob, Headers, Request, Response, TextEncoder, TextDecoder,
  ArrayBuffer, DataView, Uint8Array, Uint8ClampedArray, Uint16Array, Uint32Array,
  Int8Array, Int16Array, Int32Array, Float32Array, Float64Array,
  crypto: webcrypto, performance, setTimeout, clearTimeout, setInterval, clearInterval,
  AbortSignal, atob, btoa, SharedArrayBuffer: undefined,
  WorkerGlobalScope: class WorkerGlobalScope {},
  navigator: { hardwareConcurrency: 1, userAgent: 'MangoNodeRuntimeProbe' },
  location: new URL('http://localhost/inference-worker.js'),
  importScripts: (...scripts) => {
    for (const url of scripts) {
      console.log(`Loading runtime script: ${url}`);
      const filename = paths.get(url);
      if (!filename) throw new Error(`Uncached runtime script: ${url}`);
      vm.runInContext(readFileSync(filename, 'utf8'), context, { filename });
    }
  },
  fetch: async (input, options) => {
    const url = input.toString();
    if (url === 'http://localhost/assets/model.tflite') {
      return new Response(await readFile(path.join(project, 'public/assets/model.tflite')));
    }
    if (paths.has(url)) {
      return new Response(await readFile(paths.get(url)), { headers: { 'Content-Type': url.endsWith('.wasm') ? 'application/wasm' : 'text/javascript' } });
    }
    if (url.startsWith('blob:')) return fetch(input, options);
    throw new Error(`Unexpected worker network request: ${url}`);
  },
  postMessage: (message) => {
    if (message.type === 'status') console.log(message.message);
    else if (message.type === 'error') reject(new Error(message.message));
    else if (message.type === 'result') finish(message);
  },
};
context = vm.createContext(sandbox);
vm.runInContext('Object.setPrototypeOf(globalThis, WorkerGlobalScope.prototype); self = globalThis;', context);
const source = (await readFile(path.join(project, 'public/inference-worker.js'), 'utf8'))
  .replace("message: error instanceof Error ? error.message : 'Prediction failed.'", "message: error.stack || String(error)");
const script = new vm.Script(source, { filename: path.join(project, 'public/inference-worker.js'), importModuleDynamically: vm.constants.USE_MAIN_CONTEXT_DEFAULT_LOADER });
script.runInContext(context);
const deadline = setTimeout(() => reject(new Error('Runtime probe timed out')), 90000);
try {
  const pixels = new Uint8ClampedArray([15, 90, 25, 255, 20, 130, 35, 255, 30, 110, 40, 255, 20, 85, 15, 255]);
  context.self.onmessage({ data: { id: 1, width: 2, height: 2, pixels: pixels.buffer } });
  const result = await finished;
  console.log(JSON.stringify({ status: 'actual_worker_and_wasm_passed', input: 'synthetic_2x2_rgb_not_accuracy_data', scores: result.prediction.scores, elapsedMs: result.elapsedMs }, null, 2));
} finally { clearTimeout(deadline); }
