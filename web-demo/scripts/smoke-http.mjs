const base = process.env.DEMO_URL || 'http://127.0.0.1:4173';
const paths = ['/', '/credits.html', '/styles.css', '/app.js', '/inference-worker.js', '/model-contract.js', '/assets/model.tflite', '/assets/samples/healthy.jpg', '/assets/samples/gall-midge.jpg', '/assets/samples/sooty-mould.jpg'];
for (const path of paths) {
  const response = await fetch(new URL(path, base), { signal: AbortSignal.timeout(10000) });
  if (!response.ok) throw new Error(`${path}: ${response.status}`);
  console.log(`${response.status} ${path} ${response.headers.get('content-type')}`);
  await response.arrayBuffer();
}
const missing = await fetch(new URL('/does-not-exist', base));
if (missing.status !== 404) throw new Error('Missing files should return 404');
console.log('HTTP smoke checks passed. This does not replace a real-browser inference check.');
