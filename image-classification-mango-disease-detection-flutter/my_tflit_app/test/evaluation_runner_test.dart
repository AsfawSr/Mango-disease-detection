import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tflit_app/classifier.dart';
import 'package:my_tflit_app/evaluation.dart';
import 'package:my_tflit_app/evaluation_runner.dart';
import 'package:my_tflit_app/model_contract.dart';
import 'package:my_tflit_app/prediction.dart';

class FailingClassifier implements LeafClassifier {
  var calls = 0;
  @override
  Future<void> initialize() async {}
  @override
  Future<Prediction> predict(Uint8List bytes) async {
    if (++calls == 2) throw StateError('Controlled image failure');
    return Prediction.fromScores([0.9, 0.05, 0.05]);
  }
}

void main() {
  test('runner preserves a failed image and continues through remaining images',
      () async {
    final manifest = <String, dynamic>{
      'schema_version': 1,
      'purpose': 'development',
      'independence_confirmed': false,
      'images': [
        for (var i = 0; i < 3; i++)
          {
            'id': '$i',
            'expected_label': leafLabels[i],
            'group': 'tree-$i',
            'split': 'development',
            'sha256': sha256.convert([i]).toString(),
          }
      ],
    };
    final fake = FailingClassifier();
    final result = await evaluateBundle({
      'manifest': manifest,
      'model_sha256': modelSha256,
      'pipeline_id': pipelineId,
      'image_bytes': {
        for (var i = 0; i < 3; i++) '$i': base64Encode([i])
      },
    }, fake);
    expect(fake.calls, 3);
    expect(result['predictions'].length, 3);
    expect(result['predictions'][1]['error'],
        contains('Controlled image failure'));
    expect(buildEvaluationReport(result)['inference_errors'], 1);
  });
}
