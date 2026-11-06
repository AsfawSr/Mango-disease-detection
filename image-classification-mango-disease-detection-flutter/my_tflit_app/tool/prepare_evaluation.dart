import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:my_tflit_app/evaluation.dart';
import 'package:my_tflit_app/model_contract.dart';
import 'package:my_tflit_app/preprocessing.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
        'Usage: dart run tool/prepare_evaluation.dart <manifest.json>');
    exitCode = 64;
    return;
  }
  try {
    final file = File(args.single).absolute;
    final manifest =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final images = (manifest['images'] as List).cast<Map<String, dynamic>>();
    final imageBytes = <String, String>{};
    final split =
        manifest['purpose'] == 'independent-test' ? 'test' : 'development';
    for (final entry in images) {
      if (entry['path'] is! String) {
        throw const FormatException('Every image needs a path');
      }
      final imageFile = File.fromUri(file.uri.resolve(entry['path'] as String));
      if (await imageFile.length() > maxImageBytes) {
        throw FormatException('Image exceeds 20 MB: ${entry['id']}');
      }
      final bytes = await imageFile.readAsBytes();
      final actualHash = sha256.convert(bytes).toString();
      if (entry['sha256'] != null && entry['sha256'] != actualHash) {
        throw FormatException('Image changed: ${entry['id']}');
      }
      entry['sha256'] = actualHash;
      if (entry['split'] == split) {
        // Detect corrupt/unsupported files before spending time building a device test.
        prepareImage(bytes, width: 1, height: 1);
        imageBytes[entry['id'] as String] = base64Encode(bytes);
      }
    }
    validateManifest(manifest);
    if (imageBytes.isEmpty) {
      throw const FormatException('No images selected for evaluation');
    }
    final model = File(modelAsset);
    if (sha256.convert(await model.readAsBytes()).toString() != modelSha256) {
      throw const FormatException(
          'App model checksum differs from its contract');
    }
    final revision = Process.runSync('git', ['rev-parse', 'HEAD']);
    final dirty = Process.runSync('git', ['status', '--porcelain']);
    if (revision.exitCode != 0 || dirty.exitCode != 0) {
      throw StateError('Git revision is required');
    }
    final bundle = {
      'manifest': manifest,
      'image_bytes': imageBytes,
      'model_sha256': modelSha256,
      'pipeline_id': pipelineId,
      'source_revision': {
        'commit': revision.stdout.toString().trim(),
        'dirty': dirty.stdout.toString().trim().isNotEmpty
      },
    };
    final encoded = base64Encode(utf8.encode(jsonEncode(bundle)));
    final generated = File('integration_test/generated/evaluate_test.dart');
    await generated.parent.create(recursive: true);
    await generated.writeAsString(
        '''// Generated locally; contains private test images. Never commit this file.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_tflit_app/classifier.dart';
import 'package:my_tflit_app/evaluation_runner.dart';
import 'package:my_tflit_app/evaluation.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('evaluate frozen app pipeline', (tester) async {
    final bundle = jsonDecode(utf8.decode(base64Decode('$encoded'))) as Map<String, dynamic>;
    await tester.runAsync(() async {
      final results = await evaluateBundle(bundle, TfliteLeafClassifier());
      final report = buildEvaluationReport(results);
      binding.reportData = {'evaluation': results, 'summary': report};
      expect(report['total'], greaterThan(0));
      // The driver persists all image failures. A low accuracy is a result,
      // not a reason to discard an evaluation run.
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}
''');
    stdout.writeln(
        'Audited ${images.length} images; embedded ${imageBytes.length} for $split.');
    stdout.writeln(
        'Generated ${generated.path}. Use flutter drive to run it on an Android device.');
    if (manifest['purpose'] == 'development') {
      stdout.writeln(
          'DEVELOPMENT ONLY: results cannot establish independent accuracy.');
    }
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
