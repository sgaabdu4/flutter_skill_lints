import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:flutter_skill_lints/flutter_skill_lints.dart';
import 'package:flutter_skill_lints/src/command/analyzer_internals.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:flutter_skill_lints/src/command/request.dart';
import 'package:flutter_skill_lints/src/command/version.dart';

const _pluginName = 'flutter_skill_lints';

Map<String, AbstractAnalysisRule> pluginRules() {
  final registry = PluginRegistryImpl(_pluginName);
  FlutterSkillLintsPlugin().register(registry);
  return {...registry.warningRules, ...registry.lintRules};
}

Future<Map<String, Object?>> judge(
  CommandRequest request,
  Map<String, AbstractAnalysisRule> available,
) async {
  final unknown = request.rules.where((name) => !available.containsKey(name)).toList()..sort();
  if (unknown.isNotEmpty) throw CommandRefusal('unknown rule "${unknown.first}"');
  final rules = [for (final name in request.rules.toList()..sort()) available[name]!];
  final codes = {for (final rule in rules) ...rule.diagnosticCodes};

  final collection = _openContexts(request, rules);
  final files = <String>{};
  final findings = <_Finding>[];
  try {
    for (final context in collection.contexts) {
      for (final path in context.contextRoot.analyzedFiles()) {
        if (!path.endsWith('.dart') || !files.add(path) || codes.isEmpty) continue;
        findings.addAll(await _judgeFile(context.currentSession, path, codes));
      }
    }
  } finally {
    await collection.dispose();
  }
  findings.sort(_Finding.compare);

  return {
    'format': reportFormat,
    'version': packageVersion,
    'analyzer': analyzerVersion,
    'roots': request.roots,
    'files': files.toList()..sort(),
    'findings': [for (final finding in findings) finding.toJson()],
    'ignored': [
      for (final finding in findings)
        if (finding.isIgnored) finding.toJson(),
    ],
  };
}

Future<List<_Finding>> _judgeFile(
  AnalysisSession session,
  String path,
  Set<DiagnosticCode> codes,
) async {
  final errors = await session.getErrors(path);
  if (errors is! ErrorsResult) throw StateError('cannot analyze $path');
  final diagnostics = errors.diagnostics
      .where((diagnostic) => codes.contains(diagnostic.diagnosticCode))
      .toList();
  if (diagnostics.isEmpty) return const [];

  final parsed = session.getParsedUnit(path);
  if (parsed is! ParsedUnitResult) throw StateError('cannot parse $path');
  final ignores = IgnoreInfo.forDart(parsed.unit, parsed.content);
  return [
    for (final diagnostic in diagnostics)
      _Finding.of(
        path,
        diagnostic,
        errors.lineInfo.getLocation(diagnostic.offset),
        isIgnored:
            ignores.ignored(diagnostic) || ignores.ignored(diagnostic, pluginName: _pluginName),
      ),
  ];
}

AnalysisContextCollectionImpl _openContexts(
  CommandRequest request,
  List<AbstractAnalysisRule> rules,
) {
  final files = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
  final paths = files.pathContext;
  // In memory only: it takes the place of every options file of the judged packages.
  final options = paths.join(
    paths.rootPrefix(request.sdk),
    '.flutter_skill_lints_command',
    'analysis_options.yaml',
  );
  files.setOverlay(options, content: '', modificationStamp: 0);

  return AnalysisContextCollectionImpl(
    includedPaths: request.roots,
    sdkPath: request.sdk,
    resourceProvider: files,
    optionsFile: options,
    configureAnalysisOptionsBuilder: ({required analysisOptionsBuilder}) {
      analysisOptionsBuilder
        ..lint = true
        ..warning = false
        ..lintRules = rules
        ..propagateLinterExceptions = true
        ..unignorableDiagnosticCodeNames = {
          for (final rule in rules)
            for (final code in rule.diagnosticCodes) code.lowerCaseName,
        };
    },
  );
}

final class _Finding {
  _Finding.of(
    this.file,
    Diagnostic diagnostic,
    CharacterLocation location, {
    required this.isIgnored,
  }) : line = location.lineNumber,
       column = location.columnNumber,
       rule = diagnostic.diagnosticCode.lowerCaseName,
       severity = diagnostic.severity.name.toLowerCase(),
       message = diagnostic.message;

  final String file;
  final int line;
  final int column;
  final String rule;
  final String severity;
  final String message;
  final bool isIgnored;

  static int compare(_Finding a, _Finding b) {
    for (final order in [
      a.file.compareTo(b.file),
      a.line.compareTo(b.line),
      a.column.compareTo(b.column),
      a.rule.compareTo(b.rule),
      a.message.compareTo(b.message),
    ]) {
      if (order != 0) return order;
    }
    return 0;
  }

  Map<String, Object?> toJson() => {
    'file': file,
    'line': line,
    'column': column,
    'rule': rule,
    'severity': severity,
    'message': message,
  };
}
