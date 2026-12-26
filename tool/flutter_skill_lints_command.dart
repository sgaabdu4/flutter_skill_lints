import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/command/plugin_rules.dart';
import 'package:flutter_skill_lints/src/command/program.dart';
import 'package:riverpod_lint/main.dart' as riverpod;

import '../bin/kept_analysis.dart';

/// The rules of this package and those of riverpod_lint, with the name of that plugin in front.
Map<String, AbstractAnalysisRule> commandRules() => {
  ...pluginRules(),
  for (final MapEntry(key: name, value: rule) in rulesOf(riverpod.plugin).entries)
    'riverpod_lint/$name': rule,
};

/// The program of a release; an app names its own version of riverpod_lint, so bin/ cannot.
Future<void> main(List<String> arguments) async {
  exitCode = await runProgram(
    arguments,
    input: stdin,
    out: stdout,
    err: stderr,
    rules: commandRules(),
    keep: keepAnalysis,
  );
}
