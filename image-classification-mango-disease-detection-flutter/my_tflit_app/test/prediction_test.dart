import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:my_tflit_app/prediction.dart';
import 'package:my_tflit_app/preprocessing.dart';

void main() {
  test('ranks the actual top class and rejects ambiguous predictions', () {
    final clear = Prediction.fromScores([0.05, 0.9, 0.05]);
    expect(clear.label, 'Healthy');
    expect(clear.accepted, isTrue);
    expect(Prediction.fromScores([0.4, 0.35, 0.25]).accepted, isFalse);
  });
  test('rejects malformed probabilities rather than inventing a result', () {
    for (final values in <List<double>>[
      [],
      [0.5, 0.5],
      [double.nan, 0.5, 0.5],
      [double.infinity, 0, 0],
      [-0.1, 0.5, 0.6],
      [1.1, 0, 0],
      [0.1, 0.1, 0.1],
    ]) {
      expect(() => Prediction.fromScores(values), throwsFormatException);
    }
  });
  test('preprocessing uses RGB order and the documented normalization', () {
    final image = img.Image(width: 2, height: 1)
      ..setPixelRgb(0, 0, 255, 0, 0)
      ..setPixelRgb(1, 0, 0, 128, 255);
    final bytes = Uint8List.fromList(img.encodePng(image));
    final tensor = prepareImage(bytes, width: 2, height: 1);
    expect(tensor[0][0], [1.0, 0.0, 0.0]);
    expect(tensor[0][1][1], closeTo(128 / 255, 0.00001));
    expect(tensor[0][1][2], 1);
    expect(prepareImage(bytes, width: 3, height: 2).length, 2);
  });
  test('bad or empty photos fail explicitly', () {
    for (final bytes in [
      Uint8List(0),
      Uint8List.fromList([1, 2, 3])
    ]) {
      expect(() => prepareImage(bytes, width: 2, height: 2),
          throwsFormatException);
    }
  });
}
