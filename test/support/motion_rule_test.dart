import 'dart:math' as math;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

import '../analysis_rule_suite.dart';
import 'motion_test_packages.dart';

/// One analyzed file: [code] reports at each of [reports], or nowhere.
final class Row {
  const Row(this.name, this.code, {this.reports = const [], this.path});

  final String name;
  final String code;
  final List<String> reports;
  final String? path;
}

class _MotionRuleTest extends AnalysisRuleTest {
  _MotionRuleTest(this._rules, this._ruleName);

  final List<ScannerRule> _rules;
  final String _ruleName;

  @override
  void setUp() {
    rule = _rules.singleWhere((rule) => rule.name == _ruleName);
    newPackage('flutter').addFile('lib/material.dart', motionFlutterStub);
    newPackage('go_router').addFile('lib/go_router.dart', motionGoRouterStub);
    super.setUp();
  }

  Future<void> check(Row row) async {
    final source = '''
// ignore_for_file: undefined_identifier, undefined_function, undefined_method, undefined_class, undefined_annotation, mixin_of_non_class, undefined_named_parameter, unused_element, unused_field, unused_import, unused_local_variable
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
${row.code}''';
    final path = row.path;
    if (path == null) {
      await assertDiagnostics(source, [for (final n in row.reports) _lintAt(source, n)]);
      return;
    }
    final file = newFile('$testPackageRootPath/$path', source);
    await assertDiagnosticsInFile(file.path, [for (final n in row.reports) _lintAt(source, n)]);
  }

  T _lintAt<T>(String source, String needle) {
    final offset = source.indexOf(needle);
    if (offset < 0) throw StateError('Needle not found: $needle');
    final lineEnd = source.indexOf('\n', offset);
    final end = lineEnd < 0 ? source.length : lineEnd;
    return lint(offset, math.max(1, end - offset), name: _ruleName) as T;
  }
}

void motionRuleSuite(List<ScannerRule> rules, Map<String, List<Row>> rowsByRule) {
  for (final MapEntry(key: ruleName, value: rows) in rowsByRule.entries) {
    analysisRuleSuite<_MotionRuleTest>(ruleName, () => _MotionRuleTest(rules, ruleName), {
      for (final row in rows) row.name: (test) => test.check(row),
    });
  }
}
