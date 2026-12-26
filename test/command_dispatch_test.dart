import 'dart:io';

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/command/plugin_rules.dart';
import 'package:test/test.dart';

import 'support/command_fixture.dart';

// What a rule can override to be run some way the command does not run it.
const _otherEntries = {'createHandler', 'registerNodeProcessors2', 'pubspecVisitor'};

void main() {
  test('the command runs every kind of registration that the rules use', () {
    final uses = _Uses();
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      parseString(content: file.readAsStringSync()).unit.accept(uses);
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
    // Only riverpod_lint asks for this kind.
    final wanted = {...uses.registrations, 'NullCheckPattern'};
    expect(kinds('add', '_add'), wanted);
    expect(kinds('visit', '_run'), wanted);
    expect(uses.otherEntries, isEmpty);
    expect(uses.unreadRegistries, isEmpty);
  });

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

  test('runs a rule that asks for null check patterns', () async {
    final root = await createFixtureDirectory();
    addTearDown(() => root.delete(recursive: true));
    await writeResolvedPackage(root);
    await writeFixtureFile(
      root,
      'lib/fixture.dart',
      'bool has(Object? value) => switch (value) {\n  final some? => some == 1,\n  _ => false,\n};\n',
    );

    final report = decodeReport(
      await runFixtureCommand(
        commandInput([root], rules: ['null_check_pattern']),
        rules: {'null_check_pattern': _NullCheckPatternRule()},
      ),
    );

    expect([for (final row in reportRows(report, 'findings')) row['line']], [2]);
  });

  test('refuses a plugin that registers its rules later', () {
    expect(() => rulesOf(_LatePlugin()), throwsUnsupportedError);
  });
}

final class _Uses extends RecursiveAstVisitor<void> {
  final registrations = <String>{};
  final otherEntries = <String>[];
  final unreadRegistries = <String>[];
  var _registries = <String>{};

  @override
  void visitNamedType(NamedType node) {
    final parent = node.parent;
    if (node.name.lexeme == 'RuleVisitorRegistry' && parent is! RegularFormalParameter) {
      if (parent is! ImplementsClause) unreadRegistries.add('$parent');
    }
    super.visitNamedType(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name.startsWith('add') && _registries.contains(node.realTarget?.toSource())) {
      registrations.add(name.substring(3));
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (_otherEntries.contains(node.name.lexeme)) otherEntries.add(node.name.lexeme);
    _inside(node.parameters, () => super.visitMethodDeclaration(node));
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _inside(node.functionExpression.parameters, () => super.visitFunctionDeclaration(node));
  }

  void _inside(FormalParameterList? parameters, void Function() visit) {
    final outer = _registries;
    _registries = {
      ...outer,
      for (final parameter in parameters?.parameters ?? const <FormalParameter>[])
        if (parameter.toSource().contains('RuleVisitorRegistry')) ?parameter.name?.lexeme,
    };
    visit();
    _registries = outer;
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

final class _NullCheckPatternRule extends AnalysisRule {
  _NullCheckPatternRule() : super(name: 'null_check_pattern', description: 'Found.');

  @override
  DiagnosticCode get diagnosticCode => const LintCode('null_check_pattern', 'Found.');

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addNullCheckPattern(this, _NullCheckPatternVisitor(this));
  }
}

final class _NullCheckPatternVisitor extends SimpleAstVisitor<void> {
  _NullCheckPatternVisitor(this._rule);

  final AnalysisRule _rule;

  @override
  void visitNullCheckPattern(NullCheckPattern node) => _rule.reportAtNode(node);
}

final class _LatePlugin extends Plugin {
  @override
  String get name => 'late';

  @override
  Future<void> register(PluginRegistry registry) async {}
}
