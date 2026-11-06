import 'dart:convert';
import 'dart:io';
import 'package:my_tflit_app/evaluation.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln(
        'Usage: dart run tool/report_evaluation.dart <device-results.json> <report.json>');
    exitCode = 64;
    return;
  }
  try {
    final data =
        jsonDecode(await File(args[0]).readAsString()) as Map<String, dynamic>;
    final report = buildEvaluationReport(
        Map<String, dynamic>.from(data['evaluation'] as Map));
    final output = File(args[1]);
    await output.parent.create(recursive: true);
    await output.writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(report)}\n');
    stdout.writeln('Status: ${report['status']}');
    stdout.writeln(
        'Correct: ${report['correct']} / ${report['total']}; image failures: ${report['inference_errors']}');
    stdout.writeln('Full report: ${output.path}');
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
