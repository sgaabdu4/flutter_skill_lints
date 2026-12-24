import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:test/test.dart';

import 'support/command_fixture.dart';

// What a rule can override to be run some way the command does not run it.
const _otherEntries = {'createHandler', 'registerNodeProcessors2', 'pubspecVisitor'};

void main() {
  test('the command runs every kind of registration that the rules use', () async {
    final lib = Directory('lib').absolute;
    final collection = AnalysisContextCollection(includedPaths: [lib.path], sdkPath: dartSdk);
    addTearDown(collection.dispose);
    final uses = _Uses();
    final context = collection.contexts.single;
    for (final path in context.contextRoot.analyzedFiles()) {
      if (!path.endsWith('.dart')) continue;
      final unit = await context.currentSession.getResolvedUnit(path);
      (unit as ResolvedUnitResult).unit.accept(uses);
    }

    final dispatch = File('lib/src/command/rule_dispatch.dart').readAsStringSync();
    final methods = _Methods();
    parseString(content: dispatch).unit.accept(methods);
    Set<String> kinds(String prefix, String call) => {
      for (final MapEntry(key: name, value: body) in methods.bodies.entries)
        if (name.startsWith(prefix) && body.contains('$call(${name.substring(prefix.length)},'))
          name.substring(prefix.length),
    };

    expect(uses.registrations, isNotEmpty);
    expect(kinds('add', '_add'), uses.registrations);
    expect(kinds('visit', '_run'), uses.registrations);
    expect(uses.otherEntries, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('exits 2 when a rule asks for a registration that the command lacks', () async {
    final root = await createFixtureDirectory();
    addTearDown(() => root.delete(recursive: true));
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/fixture.dart', 'const none = null;\n');

    final result = await runFixtureCommand(
      commandInput([root], rules: ['unsupported_rule']),
      rules: {'unsupported_rule': _UnsupportedRule()},
    );

    expect(result.exitCode, 2);
    expect(result.out, isEmpty);
    expect(result.err, contains('addNullLiteral'));
  });
}

final class _Uses extends RecursiveAstVisitor<void> {
  final registrations = <String>{};
  final otherEntries = <String>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name.startsWith('add') &&
        node.realTarget?.staticType?.getDisplayString() == 'RuleVisitorRegistry') {
      registrations.add(name.substring(3));
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (_otherEntries.contains(node.name.lexeme)) otherEntries.add(node.name.lexeme);
    super.visitMethodDeclaration(node);
  }
}

final class _Methods extends RecursiveAstVisitor<void> {
  final bodies = <String, String>{};

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    bodies[node.name.lexeme] = node.body.toSource();
    super.visitMethodDeclaration(node);
  }
}

final class _UnsupportedRule extends AnalysisRule {
  _UnsupportedRule() : super(name: 'unsupported_rule', description: 'Unsupported.');

  @override
  DiagnosticCode get diagnosticCode => const LintCode('unsupported_rule', 'Unsupported.');

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addNullLiteral(this, const SimpleAstVisitor<void>());
  }
}
