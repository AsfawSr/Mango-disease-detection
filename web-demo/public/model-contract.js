export const LABELS = Object.freeze(['Gall Midge', 'Healthy', 'Sooty Mould']);
export const MODEL_SHA256 = '99d5028cdae5bf3281e560397b04007cb33801e7feca1f9e551a4fc527c89ece';
export const MAX_IMAGE_BYTES = 20 * 1024 * 1024;
export const MAX_IMAGE_PIXELS = 24_000_000;
export const CONFIDENCE_THRESHOLD = 0.7;
export const MINIMUM_MARGIN = 0.15;
export const RUNTIME_VERSIONS = Object.freeze({ tfjs: '4.9.0', tflite: '0.0.1-alpha.10' });

export function rankScores(input) {
  const scores = Array.from(input);
  if (scores.length !== 3 || scores.some((v) => !Number.isFinite(v) || v < 0 || v > 1)
      || Math.abs(scores.reduce((sum, value) => sum + value, 0) - 1) > 0.02) {
    throw new Error('The model returned invalid class probabilities.');
  }
  const ranked = scores.map((confidence, index) => ({ index, confidence, label: LABELS[index] }))
    .sort((a, b) => b.confidence - a.confidence || a.index - b.index);
  return { ...ranked[0], scores, margin: ranked[0].confidence - ranked[1].confidence,
    accepted: ranked[0].confidence >= CONFIDENCE_THRESHOLD
      && ranked[0].confidence - ranked[1].confidence >= MINIMUM_MARGIN };
}

export function inspectImage(bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length < 8 || bytes.length > MAX_IMAGE_BYTES) {
    throw new Error('Choose a JPG or PNG photo smaller than 20 MB.');
  }
  let width, height, type;
  const png = [137, 80, 78, 71, 13, 10, 26, 10];
  if (png.every((value, i) => bytes[i] === value)) {
    if (bytes.length < 33 || String.fromCharCode(...bytes.slice(12, 16)) !== 'IHDR') {
      throw new Error('This PNG appears to be damaged. Please choose another photo.');
    }
    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    width = view.getUint32(16); height = view.getUint32(20); type = 'image/png';
  } else if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    type = 'image/jpeg';
    let offset = 2;
    while (offset < bytes.length) {
      if (bytes[offset++] !== 0xff) break;
      while (offset < bytes.length && bytes[offset] === 0xff) offset++;
      const marker = bytes[offset++];
      if (marker === 0xda || marker === 0xd9) break;
      if (marker === 0x01 || (marker >= 0xd0 && marker <= 0xd7)) continue;
      if (offset + 2 > bytes.length) break;
      const length = (bytes[offset] << 8) | bytes[offset + 1];
      if (length < 2 || offset + length > bytes.length) break;
      if ([0xc0, 0xc1, 0xc2].includes(marker) && length >= 8) {
        height = (bytes[offset + 3] << 8) | bytes[offset + 4];
        width = (bytes[offset + 5] << 8) | bytes[offset + 6];
        break;
      }
      offset += length;
    }
  } else {
    throw new Error('Only JPG and PNG photos are supported.');
  }
  if (!width || !height) throw new Error('The image header could not be read. Choose a different JPG or PNG.');
  if (width * height > MAX_IMAGE_PIXELS) throw new Error('Choose a photo with 24 megapixels or fewer.');
  return { width, height, type };
}

// Explicit CPU bilinear resize with source-coordinate mapping x * scaleX and
// y * scaleY, followed by RGB / 255. This is a browser companion pipeline;
// byte-level equivalence with Dart image decoders has not been validated.
export function preparePixels(rgba, sourceWidth, sourceHeight, width, height) {
  if (![sourceWidth, sourceHeight, width, height].every((n) => Number.isInteger(n) && n > 0)
      || sourceWidth * sourceHeight > MAX_IMAGE_PIXELS || width > 1024 || height > 1024
      || rgba.length !== sourceWidth * sourceHeight * 4) {
    throw new Error('Invalid image dimensions or pixel data.');
  }
  const output = new Float32Array(width * height * 3);
  for (let y = 0; y < height; y++) {
    const sy = y * sourceHeight / height;
    const y0 = Math.floor(sy), y1 = Math.min(y0 + 1, sourceHeight - 1), fy = sy - y0;
    for (let x = 0; x < width; x++) {
      const sx = x * sourceWidth / width;
      const x0 = Math.floor(sx), x1 = Math.min(x0 + 1, sourceWidth - 1), fx = sx - x0;
      for (let c = 0; c < 3; c++) {
        const top = rgba[(y0 * sourceWidth + x0) * 4 + c] * (1 - fx) + rgba[(y0 * sourceWidth + x1) * 4 + c] * fx;
        const bottom = rgba[(y1 * sourceWidth + x0) * 4 + c] * (1 - fx) + rgba[(y1 * sourceWidth + x1) * 4 + c] * fx;
        output[(y * width + x) * 3 + c] = (top * (1 - fy) + bottom * fy) / 255;
      }
    }
  }
  return output;
}
