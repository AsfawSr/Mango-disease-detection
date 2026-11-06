import { readFile, readdir } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { MODEL_SHA256, inspectImage } from '../public/model-contract.js';

const project = fileURLToPath(new URL('../', import.meta.url));
const root = path.join(project, 'public');
const model = await readFile(path.join(root, 'assets/model.tflite'));
if (createHash('sha256').update(model).digest('hex') !== MODEL_SHA256) throw new Error('Model checksum mismatch');
const original = await readFile(path.join(project, '../image-classification-mango-disease-detection-flutter/my_tflit_app/assets/model_unquant.tflite')).catch(() => null);
if (original && !model.equals(original)) throw new Error('Browser model differs from the application model');

for (const file of ['index.html', 'credits.html']) {
  const html = await readFile(path.join(root, file), 'utf8');
  for (const match of html.matchAll(/(?:src|href)="(\/[^"#]*)/g)) {
    const urlPath = match[1].split('#')[0];
    if (!urlPath || urlPath === '/') continue;
    await readFile(path.join(root, urlPath));
  }
}
const index = await readFile(path.join(root, 'index.html'), 'utf8');
const ids = [...index.matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]);
if (new Set(ids).size !== ids.length) throw new Error('Duplicate HTML ID');
for (const anchor of index.matchAll(/href="#([^"]+)"/g)) {
  if (!ids.includes(anchor[1])) throw new Error(`Missing anchor: ${anchor[1]}`);
}
const app = await readFile(path.join(root, 'app.js'), 'utf8');
for (const selector of app.matchAll(/\$\('#([^']+)'\)/g)) {
  if (!ids.includes(selector[1])) throw new Error(`Missing application element: ${selector[1]}`);
}
for (const file of (await readdir(root)).filter((name) => name.endsWith('.js'))) {
  const result = spawnSync(process.execPath, ['--check', path.join(root, file)], { encoding: 'utf8' });
  if (result.status !== 0) throw new Error(result.stderr);
}
for (const sample of ['healthy', 'gall-midge', 'sooty-mould']) {
  const info = inspectImage(new Uint8Array(await readFile(path.join(root, `assets/samples/${sample}.jpg`))));
  console.log(`${sample}: ${info.width} × ${info.height}, ${info.type}`);
}
const deployment = JSON.parse(await readFile(path.join(project, 'vercel.json'), 'utf8'));
if (deployment.outputDirectory !== 'public') throw new Error('Unexpected Vercel output directory');
console.log('Static assets, links, application hooks, JavaScript syntax and model checksum passed.');
