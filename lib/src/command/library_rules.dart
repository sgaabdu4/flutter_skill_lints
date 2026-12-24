import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/workspace/workspace.dart';
import 'package:flutter_skill_lints/src/command/rule_dispatch.dart';

typedef UnitDiagnostics = ({ResolvedUnitResult unit, List<Diagnostic> diagnostics});

/// Runs [rules] on the library [units] the way the analyzer runs them on a library.
List<UnitDiagnostics> runRules(
  AnalysisSession session,
  List<ResolvedUnitResult> units,
  List<AbstractAnalysisRule> rules,
) {
  final listeners = [for (final _ in units) RecordingDiagnosticListener()];
  final contextUnits = [
    for (final (index, unit) in units.indexed)
      RuleContextUnit(
        file: unit.file,
        content: unit.content,
        unit: unit.unit,
        diagnosticReporter: DiagnosticReporter(listeners[index], unit.libraryFragment.source),
      ),
  ];
  final library = units.first.libraryElement;
  final defining = units.indexWhere((unit) => unit.libraryFragment == library.firstFragment);
  final context = _LibraryContext(
    session,
    units[defining < 0 ? 0 : defining],
    contextUnits,
    contextUnits[defining < 0 ? 0 : defining],
  );

  final dispatch = RuleDispatch();
  for (final rule in rules) {
    rule.registerNodeProcessors(dispatch, context);
  }
  for (final (index, unit) in units.indexed) {
    if (!unit.exists) continue;
    for (final rule in rules) {
      rule.reporter = contextUnits[index].diagnosticReporter;
    }
    context.currentUnit = contextUnits[index];
    unit.unit.accept(dispatch);
  }
  dispatch.finishLibrary();

  return [
    for (final (index, unit) in units.indexed)
      (unit: unit, diagnostics: listeners[index].diagnostics),
  ];
}

final class _LibraryContext implements RuleContext {
  _LibraryContext(this._session, this._defining, this.allUnits, this.definingUnit);

  final AnalysisSession _session;
  final ResolvedUnitResult _defining;

  @override
  final List<RuleContextUnit> allUnits;

  @override
  final RuleContextUnit definingUnit;

  @override
  RuleContextUnit? currentUnit;

  @override
  late final WorkspacePackage? package = _session.analysisContext.contextRoot.workspace
      .findPackageFor(_defining.path);

  @override
  LibraryElement get libraryElement => _defining.libraryElement;

  @override
  TypeProvider get typeProvider => _defining.typeProvider;

  @override
  TypeSystem get typeSystem => _defining.typeSystem;

  @override
  bool get isInLibDir =>
      package?.root.getFolder('lib').contains(_defining.unit.declaredFragment!.source.fullName) ??
      false;

  @override
  bool get isInTestDirectory => package?.isInTestDirectory(definingUnit.file) ?? false;

  @override
  bool isFeatureEnabled(Feature feature) => libraryElement.featureSet.isEnabled(feature);
}
