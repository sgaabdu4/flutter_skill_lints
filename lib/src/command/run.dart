import 'dart:async';
import 'dart:convert';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/command/contexts.dart';
import 'package:flutter_skill_lints/src/command/judge.dart';
import 'package:flutter_skill_lints/src/command/plugin_rules.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:flutter_skill_lints/src/command/request.dart';

const _completed = 0;
const _refused = 2;

Future<int> runCommand(
  List<int> input, {
  required StringSink out,
  required StringSink err,
  List<String> arguments = const [],
  Map<String, AbstractAnalysisRule>? rules,
  KeptAnalysis Function(String folder)? keep,
}) {
  final exitCode = Completer<int>();

  void fail(String message) {
    if (exitCode.isCompleted) return;
    err.writeln('flutter_skill_lints: ${message.split('\n').first}');
    exitCode.complete(_refused);
  }

  // The analyzer works in its own microtasks, so a failure there never reaches an await.
  unawaited(
    runZonedGuarded(
      () async {
        try {
          if (arguments.isNotEmpty) {
            throw const CommandRefusal('takes no arguments; send one JSON object on stdin');
          }
          final report = await judge(readRequest(input), rules ?? pluginRules(), keep: keep);
          if (exitCode.isCompleted) return;
          out.writeln(jsonEncode(report));
          exitCode.complete(_completed);
        } on CommandRefusal catch (refusal) {
          fail(refusal.message);
        } catch (error) {
          fail('analysis failed: $error');
        }
      },
      (error, stack) => fail('analysis failed: $error'),
      zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) => err.writeln(line)),
    ),
  );

  return exitCode.future;
}
