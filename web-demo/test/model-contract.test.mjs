import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { rankScores, preparePixels, inspectImage, MODEL_SHA256, MAX_IMAGE_PIXELS } from '../public/model-contract.js';

test('ranks scores by confidence, preserving class order', () => {
  const result = rankScores([0.01, 0.96, 0.03]);
  assert.equal(result.label, 'Healthy'); assert.equal(result.index, 1); assert.equal(result.accepted, true);
});
test('uncertain and tied predictions are not accepted', () => {
  assert.equal(rankScores([0.4, 0.3, 0.3]).accepted, false);
  const tied = rankScores([0.5, 0.5, 0]);
  assert.equal(tied.accepted, false); assert.equal(tied.index, 0);
});
test('rejects missing, nonfinite, negative and unnormalised probabilities', () => {
  for (const values of [[], [0.5, 0.5], [NaN, 0.5, 0.5], [Infinity, 0, 0], [-0.1, 0.6, 0.5], [1.1, 0, 0], [0.1, 0.1, 0.1]]) {
    assert.throws(() => rankScores(values));
  }
});
test('RGB preprocessing keeps channels and normalizes to 0–1', () => {
  const pixels = preparePixels(Uint8ClampedArray.from([255, 0, 0, 255, 0, 128, 255, 255]), 2, 1, 2, 1);
  assert.deepEqual([...pixels.slice(0, 3)], [1, 0, 0]);
  assert.ok(Math.abs(pixels[4] - 128 / 255) < 1e-6); assert.equal(pixels[5], 1);
});
test('bilinear resize interpolates rather than selecting the nearest pixel', () => {
  const pixels = preparePixels(Uint8ClampedArray.from([0, 0, 0, 255, 255, 255, 255, 255]), 2, 1, 4, 1);
  assert.equal(pixels[0], 0); assert.equal(pixels[3], 0.5); assert.equal(pixels[6], 1);
});
test('invalid and oversized tensor dimensions are rejected', () => {
  for (const dims of [[0, 1, 1, 1], [1, 1, 0, 1], [1, 1, 2048, 1], [1.5, 1, 1, 1], [MAX_IMAGE_PIXELS + 1, 1, 1, 1]]) {
    assert.throws(() => preparePixels(new Uint8ClampedArray(4), ...dims));
  }
});
test('unknown and truncated image files are rejected before decoding', () => {
  for (const bytes of [new Uint8Array(), new Uint8Array(12), Uint8Array.from([255, 216, 255, 192, 0, 1, 0, 0])]) {
    assert.throws(() => inspectImage(bytes));
  }
});
test('PNG dimensions are inspected and decompression limits enforced', () => {
  const bytes = new Uint8Array(33);
  bytes.set([137, 80, 78, 71, 13, 10, 26, 10]); bytes.set([73, 72, 68, 82], 12);
  const view = new DataView(bytes.buffer); view.setUint32(16, 640); view.setUint32(20, 480);
  assert.deepEqual(inspectImage(bytes), { width: 640, height: 480, type: 'image/png' });
  view.setUint32(16, 100000); assert.throws(() => inspectImage(bytes), /24 megapixels/);
});
test('all three real development samples have readable headers', async () => {
  for (const sample of ['healthy', 'gall-midge', 'sooty-mould']) {
    const bytes = new Uint8Array(await readFile(new URL(`../public/assets/samples/${sample}.jpg`, import.meta.url)));
    const info = inspectImage(bytes); assert.ok(info.width > 0 && info.height > 0); assert.equal(info.type, 'image/jpeg');
  }
});
test('the bundled model matches the mobile model contract', async () => {
  const bytes = await readFile(new URL('../public/assets/model.tflite', import.meta.url));
  assert.equal(createHash('sha256').update(bytes).digest('hex'), MODEL_SHA256);
});
