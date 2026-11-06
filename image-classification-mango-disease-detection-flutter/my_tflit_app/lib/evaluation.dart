import 'dart:math' as math;
import 'prediction.dart';
import 'model_contract.dart';

const dataSplits = ['training', 'validation', 'test', 'development'];

/// Audits the entire manifest before any subset is evaluated. Provenance fields
/// are human attestations; hashes cannot establish historical training use.
void validateManifest(Map<String, dynamic> manifest) {
  if (manifest['schema_version'] != 1 ||
      !['development', 'independent-test'].contains(manifest['purpose']) ||
      manifest['images'] is! List ||
      (manifest['images'] as List).isEmpty) {
    throw const FormatException(
        'Expected schema 1, a valid purpose and nonempty images');
  }
  if (manifest['purpose'] == 'independent-test' &&
      manifest['independence_confirmed'] != true) {
    throw const FormatException(
        'Independent testing requires a documented independence confirmation');
  }
  final ids = <String>{};
  final hashOwners = <String, String>{};
  final groupSplits = <String, String>{};
  for (final value in manifest['images'] as List) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid image entry');
    }
    final id = value['id'];
    final group = value['group'];
    final split = value['split'];
    final hash = value['sha256'];
    if (id is! String ||
        id.trim().isEmpty ||
        !ids.add(id) ||
        group is! String ||
        group.trim().isEmpty ||
        !dataSplits.contains(split) ||
        !leafLabels.contains(value['expected_label']) ||
        hash is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
      throw const FormatException(
          'Invalid/duplicate ID, label, group, split or SHA-256');
    }
    if (hashOwners.containsKey(hash)) {
      throw FormatException(
          'Duplicate image bytes: $id and ${hashOwners[hash]}');
    }
    hashOwners[hash] = id;
    if (groupSplits.containsKey(group) && groupSplits[group] != split) {
      throw FormatException('Group $group crosses dataset splits');
    }
    groupSplits[group] = split as String;
    if (manifest['purpose'] == 'independent-test' &&
        split == 'test' &&
        (value['reviewed_by'] is! String ||
            (value['reviewed_by'] as String).trim().isEmpty ||
            value['label_verified'] != true)) {
      throw FormatException(
          'Test label $id needs a named reviewer and verification');
    }
  }
  if (manifest['purpose'] == 'independent-test' &&
      !(manifest['images'] as List).any((e) => e['split'] == 'test')) {
    throw const FormatException('Independent-test manifest has no test images');
  }
}

List<double> wilsonInterval(int correct, int total) {
  if (total <= 0 || correct < 0 || correct > total) {
    throw ArgumentError('Invalid counts');
  }
  const z = 1.959963984540054;
  final p = correct / total;
  final denominator = 1 + z * z / total;
  final center = (p + z * z / (2 * total)) / denominator;
  final half = z *
      math.sqrt(p * (1 - p) / total + z * z / (4 * total * total)) /
      denominator;
  return [math.max(0, center - half), math.min(1, center + half)];
}

/// Reports every selected image. Errors are included in the accuracy denominator
/// and in recall; accepted-only accuracy is a separately named secondary metric.
Map<String, dynamic> buildEvaluationReport(Map<String, dynamic> results) {
  if (results['schema_version'] != 1 ||
      results['model_sha256'] != modelSha256 ||
      results['pipeline_id'] != pipelineId ||
      results['confidence_threshold'] != confidenceThreshold ||
      results['minimum_margin'] != minimumMargin) {
    throw const FormatException(
        'Results do not match the recorded model/pipeline/policy');
  }
  final manifest = Map<String, dynamic>.from(results['manifest'] as Map);
  validateManifest(manifest);
  final selectedSplit =
      manifest['purpose'] == 'independent-test' ? 'test' : 'development';
  final selected = (manifest['images'] as List)
      .where((e) => e['split'] == selectedSplit)
      .toList();
  if (selected.isEmpty) {
    throw const FormatException('No images in the selected evaluation split');
  }
  final rows = (results['predictions'] as List).cast<Map<String, dynamic>>();
  final byId = <String, Map<String, dynamic>>{};
  for (final row in rows) {
    final id = row['id'];
    if (id is! String || byId.containsKey(id)) {
      throw const FormatException('Duplicate or missing prediction ID');
    }
    byId[id] = row;
  }
  if (byId.length != selected.length) {
    throw const FormatException(
        'Predictions must cover every selected image exactly once');
  }
  final matrix = List.generate(
      leafLabels.length, (_) => List<int>.filled(leafLabels.length, 0));
  final support = List<int>.filled(leafLabels.length, 0);
  final failedByClass = List<int>.filled(leafLabels.length, 0);
  var correct = 0;
  var accepted = 0;
  var acceptedCorrect = 0;
  var errors = 0;
  for (final image in selected) {
    final row = byId[image['id']];
    if (row == null || row['sha256'] != image['sha256']) {
      throw const FormatException('Missing result or mismatched image hash');
    }
    final actual = leafLabels.indexOf(image['expected_label'] as String);
    support[actual]++;
    final error = row['error'];
    if (error != null) {
      if (error is! String || error.trim().isEmpty || row['scores'] != null) {
        throw const FormatException('Malformed failure result');
      }
      errors++;
      failedByClass[actual]++;
      continue;
    }
    final prediction = Prediction.fromScores(
        (row['scores'] as List).map((e) => (e as num).toDouble()).toList());
    matrix[actual][prediction.index]++;
    final hit = prediction.index == actual;
    if (hit) correct++;
    if (prediction.accepted) {
      accepted++;
      if (hit) acceptedCorrect++;
    }
  }
  final perClass = <String, dynamic>{};
  for (var i = 0; i < leafLabels.length; i++) {
    final tp = matrix[i][i];
    final predicted = matrix.fold<int>(0, (sum, row) => sum + row[i]);
    final precision = predicted == 0 ? null : tp / predicted;
    final recall = support[i] == 0 ? null : tp / support[i];
    final denominator = predicted + support[i];
    perClass[leafLabels[i]] = {
      'support': support[i],
      'precision': precision,
      'recall': recall,
      'f1': denominator == 0 ? null : 2 * tp / denominator,
      'inference_errors': failedByClass[i],
    };
  }
  final interval = wilsonInterval(correct, selected.length);
  final independent = manifest['purpose'] == 'independent-test';
  return {
    'schema_version': 1,
    'status': independent
        ? 'independent_test_requires_evidence_review'
        : 'development_only_not_validated_accuracy',
    'model_sha256': modelSha256,
    'pipeline_id': pipelineId,
    'confidence_threshold': confidenceThreshold,
    'minimum_margin': minimumMargin,
    'total': selected.length,
    'correct': correct,
    'top1_accuracy': correct / selected.length,
    'top1_wilson_95_interval': interval,
    'point_estimate_at_least_90_percent': correct / selected.length >= 0.9,
    'lower_95_bound_at_least_90_percent': interval.first >= 0.9,
    'all_classes_present': support.every((n) => n > 0),
    'inference_errors': errors,
    'accepted': accepted,
    'acceptance_coverage': accepted / selected.length,
    'rejected_or_failed': selected.length - accepted,
    'accepted_prediction_accuracy':
        accepted == 0 ? null : acceptedCorrect / accepted,
    'labels': leafLabels,
    'confusion_matrix_rows_actual_columns_predicted': matrix,
    'per_class': perClass,
    'runtime': results['runtime'],
    'source_revision': results['source_revision'],
    'limitations': [
      if (!independent)
        'Inherited/development data cannot substantiate independent model accuracy.',
      'Input normalization compatibility with the original model export remains unverified.',
      'Confidence and margin thresholds are provisional, not calibrated correctness guarantees.',
      'Wilson intervals assume independent observations; inspect group clustering before population claims.',
      'High confidence does not establish that an image is a supported mango-leaf condition.',
    ],
  };
}
