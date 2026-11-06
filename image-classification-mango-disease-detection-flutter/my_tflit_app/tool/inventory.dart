import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:my_tflit_app/prediction.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln(
        'Usage: dart run tool/inventory.dart <dataset-directory> <output-manifest.json>');
    exitCode = 64;
    return;
  }
  try {
    final directory = Directory(args[0]);
    final images = <Map<String, dynamic>>[];
    var id = 0;
    for (final label in leafLabels) {
      final files = Directory('${directory.path}/$label')
          .listSync()
          .whereType<File>()
          .where((f) => RegExp(r'\.(jpg|jpeg|png)$', caseSensitive: false)
              .hasMatch(f.path))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final file in files) {
        images.add({
          'id': 'inherited-${++id}',
          'path': file.absolute.uri.toString(),
          'expected_label': label,
          'group': 'inherited-provenance-unknown',
          'split': 'development',
          'sha256': sha256.convert(await file.readAsBytes()).toString(),
          'reviewed_by': '',
          'label_verified': false,
        });
      }
    }
    final output = File(args[1]);
    await output.parent.create(recursive: true);
    await output.writeAsString('${const JsonEncoder.withIndent('  ').convert({
          'schema_version': 1,
          'purpose': 'development',
          'independence_confirmed': false,
          'notes':
              'Inherited data: training membership and labels unverified. Development use only.',
          'images': images,
        })}\n');
    stdout.writeln(
        'Inventoried ${images.length} development images. No accuracy has been measured.');
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
