import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/command/contexts.dart';
import 'package:flutter_skill_lints/src/command/run.dart';

/// Leaves [input] unread when there are arguments, because the command refuses them.
Future<int> runProgram(
  List<String> arguments, {
  required Stream<List<int>> input,
  required IOSink out,
  required IOSink err,
  KeptAnalysis Function(String folder)? keep,
  Map<String, AbstractAnalysisRule>? rules,
}) async {
  final bytes = arguments.isEmpty
      ? await input.fold<List<int>>([], (bytes, chunk) => bytes..addAll(chunk))
      : const <int>[];
  final code = await runCommand(
    bytes,
    arguments: arguments,
    out: out,
    err: err,
    rules: rules,
    keep: keep,
  );
  await out.flush();
  await err.flush();
  return code;
}
