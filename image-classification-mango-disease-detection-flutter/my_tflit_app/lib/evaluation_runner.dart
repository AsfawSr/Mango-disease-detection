import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'classifier.dart';
import 'evaluation.dart';
import 'model_contract.dart';
import 'prediction.dart';

Future<Map<String, dynamic>> evaluateBundle(
    Map<String, dynamic> bundle, LeafClassifier classifier) async {
  final manifest = Map<String, dynamic>.from(bundle['manifest'] as Map);
  validateManifest(manifest);
  if (bundle['model_sha256'] != modelSha256 ||
      bundle['pipeline_id'] != pipelineId) {
    throw const FormatException('Bundle model/pipeline does not match the app');
  }
  await classifier.initialize();
  final split =
      manifest['purpose'] == 'independent-test' ? 'test' : 'development';
  final images = (manifest['images'] as List).where((e) => e['split'] == split);
  final predictions = <Map<String, dynamic>>[];
  for (final image in images) {
    final row = <String, dynamic>{'id': image['id'], 'sha256': image['sha256']};
    try {
      final bytes =
          base64Decode((bundle['image_bytes'] as Map)[image['id']] as String);
      if (sha256.convert(bytes).toString() != image['sha256']) {
        throw const FormatException('Image checksum mismatch');
      }
      final stopwatch = Stopwatch()..start();
      final prediction = await classifier.predict(bytes);
      row['scores'] = prediction.scores;
      row['elapsed_ms'] = stopwatch.elapsedMilliseconds;
    } catch (error) {
      row['error'] = error.toString();
    }
    predictions.add(row);
  }
  return {
    'schema_version': 1,
    'manifest': manifest,
    'model_sha256': modelSha256,
    'pipeline_id': pipelineId,
    'confidence_threshold': confidenceThreshold,
    'minimum_margin': minimumMargin,
    'source_revision': bundle['source_revision'],
    'runtime': {
      'os': Platform.operatingSystem,
      'os_version': Platform.operatingSystemVersion,
      'dart': Platform.version,
      'mode': kReleaseMode
          ? 'release'
          : kProfileMode
              ? 'profile'
              : 'debug'
    },
    'predictions': predictions,
  };
}
