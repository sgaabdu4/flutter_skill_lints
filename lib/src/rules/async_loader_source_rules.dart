import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/additional_lints/type_checker.dart';
import 'package:flutter_skill_lints/src/ast_utils.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

final List<ScannerRule> asyncLoaderSourceRules = [
  /// A reload keeps the old value, so a loader arm ahead of the value arm hides it.
  scannerRule(
    code: const LintCode(
      'async_value_loader_before_value',
      'A loader that comes before the value case hides data during a reload.',
      correctionMessage:
          'Handle AsyncValue(hasValue: true, :final requireValue) first, then the error, '
          'then _ for the loader.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description:
        'Flags AsyncValue switch arms and isLoading returns that show a loader before the value '
        'is handled.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      for (final node in collectNodes<AstNode>(context.unit)) {
        final found = switch (node) {
          SwitchExpression() => _loaderArm(node.expression, [
            for (final arm in node.cases) (arm.guardedPattern, arm.expression),
          ]),
          SwitchStatement() => _loaderArm(node.expression, _statementArms(node.members)),
          IfStatement(caseClause: null) when _returnsLoaderWhileLoading(node) => node,
          _ => null,
        };
        if (found != null) reporter.reportNode(context, found);
      }
    },
  ),
];

typedef _Arm = (GuardedPattern pattern, Expression? result);

/// An empty case falls through to the next body.
List<_Arm> _statementArms(List<SwitchMember> members) => [
  for (final (index, member) in members.indexed)
    if (member is SwitchPatternCase)
      (
        member.guardedPattern,
        members
            .skip(index)
            .map((later) => later.statements)
            .where((statements) => statements.isNotEmpty)
            .firstOrNull
            ?.whereType<ReturnStatement>()
            .firstOrNull
            ?.expression,
      ),
];

GuardedPattern? _loaderArm(Expression scrutinee, List<_Arm> arms) {
  if (!isRiverpodAsyncValue(scrutinee.staticType)) return null;
  for (final (pattern, result) in arms) {
    final alternatives = _alternatives(pattern.pattern).toList();
    if (alternatives.any(_isValuePattern)) return null;
    final guard = pattern.whenClause?.expression;
    if (guard != null &&
        alternatives.any(_isCatchAll) &&
        _requiresValue(guard, scrutinee.toSource())) {
      return null;
    }
    final matchesLoading = guard == null
        ? alternatives.any(_isLoadingPattern)
        : _isLoadingWithoutValueTest(guard, scrutinee.toSource());
    if (matchesLoading && _isLoader(result)) return pattern;
  }
  return null;
}

Iterable<DartPattern> _alternatives(DartPattern pattern) sync* {
  switch (pattern) {
    case LogicalOrPattern(:final leftOperand, :final rightOperand):
      yield* _alternatives(leftOperand);
      yield* _alternatives(rightOperand);
    case ParenthesizedPattern(pattern: final inner):
      yield* _alternatives(inner);
    default:
      yield pattern;
  }
}

String? _asyncPatternName(ObjectPattern pattern) {
  final element = pattern.type.element;
  return element != null && isRiverpodLibrary(element.library) ? element.name : null;
}

bool _isCatchAll(DartPattern pattern) => switch (pattern) {
  WildcardPattern(type: null) => true,
  ObjectPattern(:final fields) => fields.isEmpty && _asyncPatternName(pattern) == 'AsyncValue',
  _ => false,
};

/// AsyncData never matches a reload, so only the base class and AsyncLoading keep reload data.
bool _isValuePattern(DartPattern pattern) {
  if (pattern is! ObjectPattern) return false;
  final name = _asyncPatternName(pattern);
  if (name != 'AsyncValue' && name != 'AsyncLoading') return false;
  return pattern.fields.any(
    (field) => switch (field.effectiveName) {
      'hasValue' => _isConstant(field.pattern, true),
      'value' => _excludesNull(field.pattern),
      _ => false,
    },
  );
}

bool _excludesNull(DartPattern pattern) => switch (pattern) {
  NullCheckPattern() => true,
  RelationalPattern(:final operator, :final operand) =>
    operator.lexeme == '!=' && operand is NullLiteral,
  DeclaredVariablePattern(:final type) ||
  WildcardPattern(:final type) => _isNonNullable(type?.type),
  _ => false,
};

bool _isNonNullable(DartType? type) =>
    type != null && type is! DynamicType && type.nullabilitySuffix == NullabilitySuffix.none;

bool _isLoadingPattern(DartPattern pattern) {
  if (pattern is! ObjectPattern) return false;
  final name = _asyncPatternName(pattern);
  if (name != 'AsyncValue' && name != 'AsyncLoading') return false;
  if (pattern.fields.any(
    (field) => const {'hasValue', 'value', 'requireValue'}.contains(field.effectiveName),
  )) {
    return false;
  }
  final flags = pattern.fields.where(
    (field) => const {'isLoading', 'isReloading'}.contains(field.effectiveName),
  );
  if (flags.isEmpty) return name == 'AsyncLoading' && pattern.fields.isEmpty;
  return flags.any((field) => _isConstant(field.pattern, true));
}

bool _isConstant(DartPattern pattern, bool value) =>
    pattern is ConstantPattern &&
    pattern.expression is BooleanLiteral &&
    (pattern.expression as BooleanLiteral).value == value;

(String, String)? _member(Expression expression) => switch (expression) {
  PrefixedIdentifier(:final prefix, :final identifier) => (prefix.toSource(), identifier.name),
  PropertyAccess(:final realTarget, :final propertyName) => (
    realTarget.toSource(),
    propertyName.name,
  ),
  _ => null,
};

const _valueMembers = {'hasValue', 'value', 'requireValue', 'valueOrNull'};

Iterable<Expression> _operands(Expression condition) sync* {
  final expression = condition.unParenthesized;
  if (expression is BinaryExpression &&
      (expression.operator.lexeme == '&&' || expression.operator.lexeme == '||')) {
    yield* _operands(expression.leftOperand);
    yield* _operands(expression.rightOperand);
  } else {
    yield expression;
  }
}

Expression? _localInitializer(SimpleIdentifier node) {
  final element = node.element;
  if (element is! LocalVariableElement) return null;
  return collectNodes<VariableDeclaration>(node.root)
      .where((declaration) => declaration.declaredFragment?.element == element)
      .firstOrNull
      ?.initializer;
}

/// Whether [condition] reads the value of [target], directly or through a local.
bool _testsValue(Expression condition, String target) =>
    collectNodes<Expression>(condition).any((node) {
      final member = _member(node);
      if (member != null) return member.$1 == target && _valueMembers.contains(member.$2);
      final initializer = node is SimpleIdentifier ? _localInitializer(node) : null;
      return initializer != null && _testsValue(initializer, target);
    });

/// Whether [guard] can pass only when [target] holds a value.
bool _requiresValue(Expression guard, String target) {
  final expression = guard.unParenthesized;
  return switch (expression) {
    BinaryExpression(:final leftOperand, :final operator, :final rightOperand) =>
      switch (operator.lexeme) {
        '&&' => _requiresValue(leftOperand, target) || _requiresValue(rightOperand, target),
        '!=' => rightOperand is NullLiteral && _testsValue(leftOperand, target),
        _ => false,
      },
    SimpleIdentifier() => switch (_localInitializer(expression)) {
      final initializer? => _requiresValue(initializer, target),
      null => false,
    },
    _ => _member(expression) == (target, 'hasValue'),
  };
}

/// Neither a reload nor a refresh: the first load, which has no value to hide.
bool _isFirstLoadOnly(Expression condition, String target) {
  final negated = {
    for (final operand in _operands(condition))
      if (operand case PrefixExpression(:final operator, :final operand)
          when operator.lexeme == '!')
        _member(operand.unParenthesized),
  };
  return negated.contains((target, 'isReloading')) && negated.contains((target, 'isRefreshing'));
}

bool _isLoadingWithoutValueTest(Expression condition, String target) =>
    !_testsValue(condition, target) &&
    !_isFirstLoadOnly(condition, target) &&
    _operands(condition).any((operand) {
      final member = _member(operand);
      return member != null &&
          member.$1 == target &&
          (member.$2 == 'isLoading' || member.$2 == 'isReloading');
    });

bool _returnsLoaderWhileLoading(IfStatement node) {
  for (final operand in _operands(node.expression)) {
    final target = switch (operand) {
      PrefixedIdentifier(:final prefix) => prefix,
      PropertyAccess(:final realTarget) => realTarget,
      _ => null,
    };
    if (target == null || !isRiverpodAsyncValue(target.staticType)) continue;
    if (!_isLoadingWithoutValueTest(node.expression, target.toSource())) continue;
    final branch = node.thenStatement;
    final statements = branch is Block ? branch.statements : [branch];
    return statements.whereType<ReturnStatement>().any((s) => _isLoader(s.expression)) &&
        !_valueReturnedEarlier(node, target.toSource());
  }
  return false;
}

bool _valueReturnedEarlier(IfStatement node, String target) {
  for (AstNode child = node; child.parent != null; child = child.parent!) {
    final parent = child.parent;
    if (parent is FunctionBody) return false;
    if (parent is! Block) continue;
    for (final statement in parent.statements.takeWhile((statement) => statement != child)) {
      if (statement is IfStatement &&
          collectNodes<ReturnStatement>(statement.thenStatement).isNotEmpty &&
          _handlesValue(statement, target)) {
        return true;
      }
    }
  }
  return false;
}

bool _handlesValue(IfStatement statement, String target) {
  final pattern = statement.caseClause?.guardedPattern.pattern;
  if (pattern != null) {
    return statement.expression.toSource() == target && _isValuePattern(pattern);
  }
  return _testsValue(statement.expression, target);
}

final _loaderClassName = RegExp(
  'Loader|Loading|Skeleton|Shimmer|Spinner|ProgressIndicator|ActivityIndicator',
);

bool _isLoader(Expression? expression) {
  final value = expression?.unParenthesized;
  if (value is! InstanceCreationExpression) return false;
  final type = value.staticType;
  if (type is! InterfaceType || !flutterWidgetChecker.isSuperOf(type.element)) return false;
  if (_loaderClassName.hasMatch(type.element.name ?? '')) return true;
  return _isLoader(
    namedArgumentExpression(value.argumentList, 'child') ??
        namedArgumentExpression(value.argumentList, 'body') ??
        namedArgumentExpression(value.argumentList, 'sliver'),
  );
}
