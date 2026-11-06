import { inspectImage, MAX_IMAGE_BYTES, MAX_IMAGE_PIXELS } from './model-contract.js';

const $ = (selector) => document.querySelector(selector);
const photoInput = $('#photo-input');
const dropArea = $('#drop-area');
const preview = $('#photo-preview');
const analyzeButton = $('#analyze-button');
const clearButton = $('#clear-photo');
const errorMessage = $('#error-message');
const sampleButtons = [...document.querySelectorAll('[data-sample]')];
const sampleNames = { healthy: 'Healthy', 'gall-midge': 'Gall Midge', 'sooty-mould': 'Sooty Mould' };
let selected;
let busy = false;
let worker;
let sequence = 0;
let selectionVersion = 0;
let timeout;

function setState(label, state = '') {
  $('#state-label').textContent = label;
  $('#result-state').className = `result-state ${state}`;
}

function setBusy(value) {
  busy = value;
  analyzeButton.disabled = value || !selected;
  photoInput.disabled = value;
  dropArea.setAttribute('aria-disabled', String(value));
  sampleButtons.forEach((button) => { button.disabled = value; });
  $('#result-panel').setAttribute('aria-busy', String(value));
  $('#analyze-label').textContent = value ? 'Analyzing leaf…' : 'Analyze leaf';
}

function resetReadout() {
  $('#confidence-block').hidden = true;
  $('#result-kicker').textContent = 'A FRESH PAIR OF EYES';
  $('#result-title').textContent = 'Every leaf has a story.';
  $('#result-description').textContent = 'Choose a photo, then let the model take a closer look. The first run downloads the browser engine and model.';
  $('#inference-time').textContent = 'No prediction yet';
  document.querySelectorAll('.score-row').forEach((row) => {
    row.classList.remove('top-score'); row.querySelector('.score-value').textContent = '—';
    row.querySelector('progress').value = 0;
  });
}

function clearSelection() {
  sequence++; selectionVersion++;
  clearTimeout(timeout);
  worker?.terminate(); worker = undefined;
  if (selected?.url) URL.revokeObjectURL(selected.url);
  selected = undefined; photoInput.value = '';
  preview.hidden = true; preview.removeAttribute('src');
  $('#empty-preview').hidden = false; clearButton.hidden = true;
  dropArea.classList.remove('has-photo'); errorMessage.hidden = true;
  $('#file-description').textContent = 'Your photo stays in this browser.';
  sampleButtons.forEach((button) => button.setAttribute('aria-pressed', 'false'));
  resetReadout(); setState('Waiting for a photo'); setBusy(false);
}

function showError(message) {
  errorMessage.textContent = message;
  errorMessage.hidden = false;
  setState('Please try again', 'warning');
  $('#result-kicker').textContent = 'A SMALL SETBACK';
  $('#result-title').textContent = 'Let’s try another look.';
  $('#result-description').textContent = 'No prediction was made. Choose another photo or retry when your connection is available.';
  setBusy(false);
}

async function decodePhoto(blob) {
  if (typeof createImageBitmap === 'function') {
    return createImageBitmap(blob, { imageOrientation: 'from-image' });
  }
  const image = new Image();
  const url = URL.createObjectURL(blob);
  try { image.src = url; await image.decode(); return image; }
  finally { URL.revokeObjectURL(url); }
}

async function selectPhoto(file, sample) {
  if (busy) return;
  clearSelection();
  const version = selectionVersion;
  try {
    if (!file || file.size > MAX_IMAGE_BYTES) throw new Error('Choose a JPG or PNG photo smaller than 20 MB.');
    const bytes = new Uint8Array(await file.arrayBuffer());
    const info = inspectImage(bytes);
    const blob = new Blob([bytes], { type: info.type });
    const image = await decodePhoto(blob);
    try {
      const width = image.width || image.naturalWidth, height = image.height || image.naturalHeight;
      if (!width || !height || width * height > MAX_IMAGE_PIXELS) throw new Error('Choose a photo with 24 megapixels or fewer.');
      if (version !== selectionVersion) return;
      const canvas = document.createElement('canvas');
      canvas.width = width; canvas.height = height;
      const context = canvas.getContext('2d', { willReadFrequently: true });
      if (!context) throw new Error('This browser cannot prepare the photo.');
      context.drawImage(image, 0, 0);
      selected = { pixels: context.getImageData(0, 0, width, height).data, width, height, url: URL.createObjectURL(blob) };
      canvas.width = canvas.height = 0;
    } finally { image.close?.(); }
    if (version !== selectionVersion) return;
    preview.src = selected.url; preview.hidden = false;
    $('#empty-preview').hidden = true; clearButton.hidden = false;
    dropArea.classList.add('has-photo');
    $('#file-description').textContent = sample
      ? `${sampleNames[sample]} · development sample` : `${file.name || 'Selected photo'} · ${(file.size / 1024).toFixed(0)} KB`;
    sampleButtons.forEach((button) => button.setAttribute('aria-pressed', String(button.dataset.sample === sample)));
    $('#result-title').textContent = 'Ready for a closer look.';
    $('#result-description').textContent = 'Select “Analyze leaf” to run the experimental model. The prediction is computed here in your browser.';
    setState('Photo ready'); setBusy(false);
  } catch (error) {
    if (version === selectionVersion) showError(error.message || 'This photo could not be read.');
  }
}

function showPrediction(prediction, elapsedMs) {
  $('#result-kicker').textContent = prediction.accepted ? 'THE MODEL SUGGESTS' : 'AN UNCERTAIN RESULT';
  $('#result-title').textContent = prediction.accepted ? prediction.label : 'Let’s take another look.';
  $('#result-description').textContent = prediction.accepted
    ? 'An experimental prediction, not a confirmed diagnosis. Only three classes are supported.'
    : 'The scores are too close or too low to show a confident result. Try a clearer photo of a single leaf.';
  $('#confidence-value').textContent = `${(prediction.confidence * 100).toFixed(1)}%`;
  $('#confidence-block').hidden = false;
  document.querySelectorAll('.score-row').forEach((row) => {
    const index = Number(row.dataset.class);
    row.classList.toggle('top-score', index === prediction.index);
    row.querySelector('.score-value').textContent = `${(prediction.scores[index] * 100).toFixed(1)}%`;
    row.querySelector('progress').value = prediction.scores[index];
  });
  $('#inference-time').textContent = `${elapsedMs.toLocaleString()} ms inference`;
  setState(prediction.accepted ? 'Prediction complete' : 'Unable to classify reliably', prediction.accepted ? '' : 'warning');
  setBusy(false);
}

function analyze() {
  if (!selected || busy) return;
  resetReadout(); errorMessage.hidden = true;
  setBusy(true); setState('Preparing the browser model…', 'loading');
  $('#result-title').textContent = 'Taking a closer look.';
  $('#result-description').textContent = 'The first run may take a moment while the engine downloads. Your photo is not uploaded.';
  const id = ++sequence;
  try {
    if (!window.Worker || !window.crypto?.subtle) throw new Error('Use a current browser over HTTPS or localhost to try the model.');
    worker ??= new Worker(new URL('./inference-worker.js', import.meta.url));
    worker.onmessage = ({ data }) => {
      if (data.id !== sequence || !busy) return;
      if (data.type === 'status') { setState(data.message, 'loading'); return; }
      clearTimeout(timeout);
      if (data.type === 'result') showPrediction(data.prediction, data.elapsedMs);
      else {
        worker.terminate(); worker = undefined;
        showError(`The browser model could not complete this run. ${data.message} Please retry.`);
      }
    };
    worker.onerror = () => {
      if (id !== sequence || !busy) return;
      clearTimeout(timeout); worker.terminate(); worker = undefined;
      showError('The browser engine could not start. Check your connection and try a current Chrome, Edge, Firefox, or Safari browser.');
    };
    timeout = setTimeout(() => {
      if (id !== sequence || !busy) return;
      worker?.terminate(); worker = undefined;
      showError('The model took too long to respond. Check your connection and try again.');
    }, 90000);
    // Structured cloning retains the selected photo for retry; it is sent only
    // to this site's local worker, never to a network endpoint.
    worker.postMessage({ id, pixels: selected.pixels.buffer, width: selected.width, height: selected.height });
  } catch (error) { clearTimeout(timeout); showError(error.message); }
}

dropArea.addEventListener('click', () => { if (!busy) photoInput.click(); });
dropArea.addEventListener('keydown', (event) => {
  if (['Enter', ' '].includes(event.key)) { event.preventDefault(); if (!busy) photoInput.click(); }
});
photoInput.addEventListener('change', () => { if (photoInput.files[0]) selectPhoto(photoInput.files[0]); });
for (const name of ['dragenter', 'dragover']) {
  dropArea.addEventListener(name, (event) => { event.preventDefault(); if (!busy) dropArea.classList.add('dragging'); });
}
for (const name of ['dragleave', 'drop']) {
  dropArea.addEventListener(name, (event) => { event.preventDefault(); dropArea.classList.remove('dragging'); });
}
dropArea.addEventListener('drop', (event) => {
  if (!busy && event.dataTransfer?.files[0]) selectPhoto(event.dataTransfer.files[0]);
});
sampleButtons.forEach((button) => button.addEventListener('click', async () => {
  if (busy) return;
  const sample = button.dataset.sample;
  const version = ++selectionVersion;
  try {
    errorMessage.hidden = true;
    const response = await fetch(`/assets/samples/${sample}.jpg`, { signal: AbortSignal.timeout(15000) });
    if (!response.ok) throw new Error('The sample photo could not load. Please choose your own photo.');
    const blob = await response.blob();
    if (version !== selectionVersion || busy) return;
    await selectPhoto(new File([blob], `${sample}.jpg`, { type: 'image/jpeg' }), sample);
  } catch (error) { if (version === selectionVersion && !busy) showError(error.message); }
}));
analyzeButton.addEventListener('click', analyze);
clearButton.addEventListener('click', clearSelection);
window.addEventListener('pagehide', () => { worker?.terminate(); if (selected?.url) URL.revokeObjectURL(selected.url); });
$('#year').textContent = String(new Date().getFullYear());
