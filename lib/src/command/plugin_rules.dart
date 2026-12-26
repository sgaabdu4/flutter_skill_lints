import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/flutter_skill_lints.dart';

Map<String, AbstractAnalysisRule> pluginRules() => rulesOf(FlutterSkillLintsPlugin());

Map<String, AbstractAnalysisRule> rulesOf(Plugin plugin) {
  final registry = _RuleCollector();
  if (plugin.register(registry) is Future<void>) {
    throw UnsupportedError('${plugin.name} registers its rules later');
  }
  return registry.rules;
}

// Fixes and assists are editor features, so the command drops them.
final class _RuleCollector implements PluginRegistry {
  final rules = <String, AbstractAnalysisRule>{};

  @override
  void registerWarningRule(AbstractAnalysisRule rule) => rules[rule.name.toLowerCase()] = rule;

  @override
  void registerLintRule(AbstractAnalysisRule rule) => rules[rule.name.toLowerCase()] = rule;

  @override
  void registerFixForRule(DiagnosticCode code, Object? generator) {}

  @override
  void registerAssist(Object? generator) {}

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('unsupported registration: ${invocation.memberName}');
}
