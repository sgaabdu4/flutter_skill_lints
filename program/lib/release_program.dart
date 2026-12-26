import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/command.dart' as command;
import 'package:riverpod_lint/main.dart' as riverpod;

/// The rules of this package and those of riverpod_lint, with the name of that plugin in front.
Map<String, AbstractAnalysisRule> commandRules() => {
  ...command.pluginRules(),
  for (final MapEntry(key: name, value: rule) in command.rulesOf(riverpod.plugin).entries)
    'riverpod_lint/$name': rule,
};

Future<void> main(List<String> arguments) => command.main(arguments, commandRules());
