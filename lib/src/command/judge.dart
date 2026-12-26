import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:flutter_skill_lints/src/command/contexts.dart';
import 'package:flutter_skill_lints/src/command/ignore_comments.dart';
import 'package:flutter_skill_lints/src/command/in_order.dart';
import 'package:flutter_skill_lints/src/command/library_rules.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:flutter_skill_lints/src/command/request.dart';
import 'package:flutter_skill_lints/src/command/resolution.dart';
import 'package:flutter_skill_lints/src/command/version.dart';

Future<Map<String, Object?>> judge(
  CommandRequest request,
  Map<String, AbstractAnalysisRule> available, {
  KeptAnalysis Function(String folder)? keep,
}) async {
  final unknown = request.rules.where((name) => !available.containsKey(name)).toList()..sort();
  if (unknown.isNotEmpty) throw CommandRefusal('unknown rule "${unknown.first}"');
  final rules = <String, List<AbstractAnalysisRule>>{};
  for (final name in request.rules.toList()..sort()) {
    final plugin = name.contains('/') ? name.substring(0, name.indexOf('/')) : ownPlugin;
    (rules[plugin] ??= []).add(available[name]!);
  }

  final kept = switch ((request.store, keep)) {
    (null, _) => null,
    (_, null) => throw const CommandRefusal('this program keeps no store'),
    (final folder?, final keep?) => keep(folder),
  };
  final collection = openContexts(
    request.roots,
    request.sdk,
    kept?.open ?? AnalysisContextCollection.new,
  );
  final asked = request.files;
  final files = <String>{};
  final findings = <_Finding>[];
  try {
    final work = [
      for (final context in collection.contexts)
        (
          context,
          [
            for (final path in context.contextRoot.analyzedFiles())
              if (path.endsWith('.dart') && (asked?.contains(path) ?? true) && files.add(path))
                path,
          ],
        ),
    ];
    for (final path in asked ?? const <String>{}) {
      if (!files.contains(path)) throw CommandRefusal('no root holds the Dart file $path');
    }
    // An unresolved package or config refuses before the first library is analyzed.
    for (final (context, paths) in work) {
      if (asked != null && paths.isEmpty) continue;
      requireResolved(context.contextRoot, paths);
    }
    final judges = [
      for (final (context, paths) in work)
        (_Libraries(context.currentSession, rules, files), paths),
    ];
    await inOrder(
      [
        for (final (libraries, paths) in judges)
          for (final path in paths) (libraries, path),
      ],
      (step) async => findings.addAll(await step.$1.judge(step.$2)),
      reason: 'Rules keep state for one library at a time, and one library judges its parts too.',
    );
  } finally {
    await collection.dispose();
    await kept?.flush();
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

/// Judges each library once and keeps the findings of its files for when they are asked for.
final class _Libraries {
  _Libraries(this._session, this._rules, this._files);

  final AnalysisSession _session;
  final Map<String, List<AbstractAnalysisRule>> _rules;
  final Set<String> _files;
  final _judged = <String, List<_Finding>>{};

  Future<List<_Finding>> judge(String path) async {
    final known = _judged.remove(path);
    if (known != null) return known;

    final element = await _session.getUnitElement(path);
    if (element is! UnitElementResult) throw StateError('cannot analyze $path');
    final library = await _session.getResolvedLibrary(
      element.fragment.element.firstFragment.source.fullName,
    );
    final units = switch (library) {
      ResolvedLibraryResult() => library.units,
      // A part that no library lists is judged alone.
      NotLibraryButPartResult() => [await _resolvedUnit(path)],
      _ => throw StateError('cannot analyze $path'),
    };
    for (final unit in units) {
      if (_files.contains(unit.path)) requireTargets(unit);
    }
    // Two plugins can have a code with the same name.
    for (final MapEntry(key: plugin, value: rules) in _rules.entries) {
      final codes = {for (final rule in rules) ...rule.diagnosticCodes};
      for (final (:unit, :diagnostics) in runRules(_session, units, rules)) {
        (_judged[unit.path] ??= []).addAll(_findings(plugin, codes, unit, diagnostics));
      }
    }
    return _judged.remove(path) ?? (throw StateError('cannot analyze $path'));
  }

  Future<ResolvedUnitResult> _resolvedUnit(String path) async {
    final unit = await _session.getResolvedUnit(path);
    if (unit is! ResolvedUnitResult) throw StateError('cannot analyze $path');
    return unit;
  }

  List<_Finding> _findings(
    String plugin,
    Set<DiagnosticCode> codes,
    ResolvedUnitResult unit,
    List<Diagnostic> reported,
  ) {
    final diagnostics = reported
        .where((diagnostic) => codes.contains(diagnostic.diagnosticCode))
        .toList();
    if (diagnostics.isEmpty) return const [];

    final ignores = IgnoreComments(unit, plugin);
    return [
      for (final diagnostic in diagnostics)
        _Finding.of(
          plugin,
          unit.path,
          diagnostic,
          unit.lineInfo.getLocation(diagnostic.offset),
          isIgnored: ignores.hides(diagnostic),
        ),
    ];
  }
}

final class _Finding {
  _Finding.of(
    String plugin,
    this.file,
    Diagnostic diagnostic,
    CharacterLocation location, {
    required this.isIgnored,
  }) : line = location.lineNumber,
       column = location.columnNumber,
       rule = plugin == ownPlugin
           ? diagnostic.diagnosticCode.lowerCaseName
           : '$plugin/${diagnostic.diagnosticCode.lowerCaseName}',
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
