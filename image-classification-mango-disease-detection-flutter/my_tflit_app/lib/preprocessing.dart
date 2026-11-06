import 'dart:typed_data';
import 'package:image/image.dart' as img;

const maxImageBytes = 20 * 1024 * 1024;
const maxImagePixels = 24 * 1000 * 1000;

List<List<List<double>>> prepareImage(Uint8List bytes,
    {required int width, required int height}) {
  if (bytes.length < 8 || bytes.length > maxImageBytes) {
    throw const FormatException('Empty image or image exceeds 20 MB');
  }
  final isJpeg = bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff;
  final isPng = bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47;
  if (!isJpeg && !isPng) {
    throw const FormatException('Only JPG and PNG photos are supported');
  }
  // Inspect dimensions before allocation to reject excessive decompressed sizes.
  final decoder = img.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null ||
      info.width <= 0 ||
      info.height <= 0 ||
      info.width * info.height > maxImagePixels) {
    throw const FormatException(
        'Unsupported image or image exceeds 24 megapixels');
  }
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null) {
    throw const FormatException('Image could not be decoded');
  }
  final resized = img.copyResize(img.bakeOrientation(decoded),
      width: width, height: height, interpolation: img.Interpolation.linear);
  return List.generate(
      height,
      (y) => List.generate(width, (x) {
            final p = resized.getPixel(x, y);
            // Inherited normalization remains unverified against the original exporter.
            return [p.r / 255.0, p.g / 255.0, p.b / 255.0];
          }));
}
