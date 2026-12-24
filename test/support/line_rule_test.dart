import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

import 'tab_app_stub.dart';

/// Rows for a scanner rule that reports from a node to the end of its line.
abstract class LineRuleTest extends AnalysisRuleTest {
  List<ScannerRule> get rules;
  String get ruleName;

  @override
  void setUp() {
    rule = rules.singleWhere((rule) => rule.name == ruleName);
    addTabAppPackages(this);
    super.setUp();
  }

  /// Each needle marks the start of one expected diagnostic, searched in order.
  Future<void> reports(String source, List<String> needles) async {
    var from = 0;
    await assertDiagnostics(source, [
      for (final needle in needles)
        () {
          final offset = source.indexOf(needle, from);
          if (offset < 0) throw StateError('Needle not found: $needle');
          from = offset + 1;
          return lint(offset, source.indexOf('\n', offset) - offset);
        }(),
    ]);
  }

  Future<void> allows(String source) => assertNoDiagnostics(source);
}
