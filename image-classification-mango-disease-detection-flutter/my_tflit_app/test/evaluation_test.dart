import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tflit_app/evaluation.dart';
import 'package:my_tflit_app/model_contract.dart';
import 'package:my_tflit_app/prediction.dart';

Map<String, dynamic> manifest() => {
      'schema_version': 1,
      'purpose': 'development',
      'independence_confirmed': false,
      'images': [
        for (var i = 0; i < 4; i++)
          <String, dynamic>{
            'id': 'image-$i',
            'expected_label': leafLabels[[0, 0, 1, 2][i]],
            'group': 'tree-$i',
            'split': 'development',
            'sha256': List.filled(64, ['a', 'b', 'c', 'd'][i]).join(),
          },
      ],
    };

Map<String, dynamic> results() {
  final data = manifest();
  return {
    'schema_version': 1,
    'manifest': data,
    'model_sha256': modelSha256,
    'pipeline_id': pipelineId,
    'confidence_threshold': confidenceThreshold,
    'minimum_margin': minimumMargin,
    'predictions': [
      for (var i = 0; i < 4; i++)
        <String, dynamic>{
          'id': 'image-$i',
          'sha256': data['images'][i]['sha256'],
          if (i == 2)
            'error': 'Image decoding failed'
          else
            'scores': <List<double>>[
              [0.9, 0.05, 0.05],
              [0.05, 0.9, 0.05],
              [],
              [0.3, 0.3, 0.4]
            ][i],
        },
    ],
  };
}

Map<String, dynamic> clone(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

void main() {
  test(
      'errors and rejections remain in the denominator; class metrics are correct',
      () {
    final report = buildEvaluationReport(results());
    expect(report['total'], 4);
    expect(report['correct'], 2);
    expect(report['top1_accuracy'], 0.5);
    expect(report['inference_errors'], 1);
    expect(report['acceptance_coverage'], 0.5);
    expect(report['accepted_prediction_accuracy'], 0.5);
    expect(report['confusion_matrix_rows_actual_columns_predicted'], [
      [1, 1, 0],
      [0, 0, 0],
      [0, 0, 1]
    ]);
    expect(report['per_class']['Gall Midge']['precision'], 1.0);
    expect(report['per_class']['Gall Midge']['recall'], 0.5);
    expect(report['per_class']['Gall Midge']['f1'], closeTo(2 / 3, 0.00001));
    expect(report['per_class']['Healthy']['recall'], 0);
    expect(report['status'], 'development_only_not_validated_accuracy');
  });
  test('all rejected predictions produce null accepted-only accuracy', () {
    final data = results();
    for (final row in data['predictions']) {
      row.remove('error');
      row['scores'] = [0.4, 0.3, 0.3];
    }
    final report = buildEvaluationReport(data);
    expect(report['accepted_prediction_accuracy'], isNull);
    expect(report['acceptance_coverage'], 0);
  });
  test(
      'Wilson interval expresses uncertainty even for perfect observed accuracy',
      () {
    expect(wilsonInterval(90, 100)[0], closeTo(0.8256, 0.0001));
    expect(wilsonInterval(90, 100)[1], closeTo(0.9448, 0.0001));
    expect(wilsonInterval(10, 10)[0], lessThan(0.9));
    expect(() => wilsonInterval(0, 0), throwsArgumentError);
  });
  test(
      'manifest rejects duplicates, group leakage and unreviewed independent tests',
      () {
    var data = manifest();
    data['images'][1]['sha256'] = data['images'][0]['sha256'];
    expect(() => validateManifest(data), throwsFormatException);
    data = manifest();
    data['images'][1]['group'] = 'tree-0';
    data['images'][1]['split'] = 'test';
    expect(() => validateManifest(data), throwsFormatException);
    data = manifest();
    data['purpose'] = 'independent-test';
    expect(() => validateManifest(data), throwsFormatException);
    data['independence_confirmed'] = true;
    data['images'][0]['split'] = 'test';
    expect(() => validateManifest(data), throwsFormatException);
    data['images'][0]['reviewed_by'] = 'Expert reviewer';
    data['images'][0]['label_verified'] = true;
    expect(() => validateManifest(data), returnsNormally);
  });
  test(
      'report rejects missing, duplicate, mismatched and malformed predictions',
      () {
    var data = results();
    data['predictions'].removeLast();
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['predictions'][1]['id'] = 'image-0';
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['predictions'][0]['sha256'] = 'wrong';
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['predictions'][0]['scores'] = [];
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['model_sha256'] = 'different model';
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['pipeline_id'] = 'different preprocessing';
    expect(() => buildEvaluationReport(data), throwsFormatException);
    data = results();
    data['confidence_threshold'] = 0.1;
    expect(() => buildEvaluationReport(data), throwsFormatException);
  });
}
