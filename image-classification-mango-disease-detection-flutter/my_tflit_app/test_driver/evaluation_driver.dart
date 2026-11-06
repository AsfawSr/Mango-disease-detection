import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(responseDataCallback: (data) async {
      if (data == null || data['evaluation'] == null) {
        throw StateError('No evaluation results returned');
      }
      final file = File('../../evaluation/reports/device-results.json');
      await file.parent.create(recursive: true);
      await file.writeAsString(
          '${const JsonEncoder.withIndent('  ').convert(data)}\n');
      stdout.writeln('Wrote ${file.path}');
    });
