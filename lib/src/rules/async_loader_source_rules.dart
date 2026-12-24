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
        if (found == null) continue;
        final target = switch (node) {
          SwitchExpression(:final expression) ||
          SwitchStatement(:final expression) => _targetOf(expression),
          _ => null,
        };
        if (target == null || !_isValueHandledAround(node, target)) {
          reporter.reportNode(context, found);
        }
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
        _requiresValue(guard, _targetOf(scrutinee))) {
      return null;
    }
    final matchesLoading = guard == null
        ? alternatives.any(_isLoadingPattern)
        : _isLoadingWithoutValueTest(guard, _targetOf(scrutinee));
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

/// Whether [pattern] matches every state, binding parts of it at most.
bool _isCatchAll(DartPattern pattern) => switch (pattern) {
  ObjectPattern(:final fields) =>
    _asyncPatternName(pattern) == 'AsyncValue' && fields.every((f) => _bindsAnything(f.pattern)),
  _ => _bindsAnything(pattern),
};

bool _bindsAnything(DartPattern pattern) => switch (pattern) {
  WildcardPattern(type: null) || DeclaredVariablePattern(type: null) => true,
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
  NullCheckPattern() ||
  NullAssertPattern() ||
  ListPattern() ||
  MapPattern() ||
  RecordPattern() ||
  ObjectPattern() => true,
  ParenthesizedPattern(pattern: final inner) => _excludesNull(inner),
  ConstantPattern(:final expression) =>
    expression is! NullLiteral && _isNonNullable(expression.staticType),
  LogicalAndPattern(:final leftOperand, :final rightOperand) =>
    _excludesNull(leftOperand) || _excludesNull(rightOperand),
  LogicalOrPattern(:final leftOperand, :final rightOperand) =>
    _excludesNull(leftOperand) && _excludesNull(rightOperand),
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

/// The source that [expression] stands for, seen through a pattern that binds all of it.
String _targetOf(Expression expression) {
  if (expression case SimpleIdentifier(:final element?)) {
    if (_binding(expression.root, element) case (final source, null)) return source;
  }
  return expression.toSource();
}

/// The matched source of a pattern variable, and the field of it that the variable holds.
(String, String?)? _binding(AstNode root, Element element) {
  if (element is! LocalVariableElement) return null;
  AstNode? node = collectNodes<DeclaredVariablePattern>(root)
      .where((pattern) => pattern.declaredFragment?.element == element)
      .firstOrNull;
  String? field;
  while (node != null) {
    final parent = node.parent;
    switch (parent) {
      case PatternField(parent: ObjectPattern(), :final effectiveName) when field == null:
        field = effectiveName;
        node = parent.parent;
      case ParenthesizedPattern() ||
          NullCheckPattern() ||
          NullAssertPattern() ||
          LogicalAndPattern():
        node = parent;
      case PatternVariableDeclaration(:final expression):
        return (expression.toSource(), field);
      case GuardedPattern():
        final matched = switch (parent.parent) {
          SwitchExpressionCase(parent: SwitchExpression(:final expression)) ||
          SwitchPatternCase(parent: SwitchStatement(:final expression)) ||
          CaseClause(parent: IfStatement(:final expression)) ||
          CaseClause(parent: IfElement(:final expression)) => expression,
          _ => null,
        };
        return matched == null ? null : (matched.toSource(), field);
      default:
        return null;
    }
  }
  return null;
}

(String, String)? _member(Expression expression) {
  switch (expression) {
    case PrefixedIdentifier(:final prefix, :final identifier):
      return (_targetOf(prefix), identifier.name);
    case PropertyAccess(:final realTarget, :final propertyName):
      return (_targetOf(realTarget), propertyName.name);
    case SimpleIdentifier(:final element?):
      if (_binding(expression.root, element) case (final source, final field?)) {
        return (source, field);
      }
      return null;
    default:
      return null;
  }
}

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

/// Whether [guard] passes for [target] only, or always, when it holds a value.
bool _requiresValue(Expression guard, String target) {
  final expression = guard.unParenthesized;
  return switch (expression) {
    BinaryExpression(:final leftOperand, :final operator, :final rightOperand) =>
      switch (operator.lexeme) {
        '&&' || '||' => _requiresValue(leftOperand, target) || _requiresValue(rightOperand, target),
        '!=' => rightOperand is NullLiteral && _testsValue(leftOperand, target),
        _ => false,
      },
    _ when _member(expression) == (target, 'hasValue') => true,
    SimpleIdentifier() => switch (_localInitializer(expression)) {
      final initializer? => _requiresValue(initializer, target),
      null => false,
    },
    _ => false,
  };
}

/// The operands of each `!`, where `!(a || b)` negates both.
Iterable<Expression> _negated(Expression condition) sync* {
  for (final operand in _operands(condition)) {
    if (operand case PrefixExpression(:final operator, :final operand)
        when operator.lexeme == '!') {
      yield* _operands(operand);
    }
  }
}

/// Neither a reload nor a refresh: the first load, which has no value to hide.
bool _isFirstLoadOnly(Expression condition, String target) {
  final negated = {for (final operand in _negated(condition)) _member(operand)};
  return negated.contains((target, 'isReloading')) && negated.contains((target, 'isRefreshing'));
}

bool _isLoadingWithoutValueTest(Expression condition, String target) =>
    !_testsValue(condition, target) &&
    !_isFirstLoadOnly(condition, target) &&
    _operands(condition).any((operand) {
      if (operand is SimpleIdentifier) return false;
      final member = _member(operand);
      return member == (target, 'isLoading') || member == (target, 'isReloading');
    });

bool _returnsLoaderWhileLoading(IfStatement node) {
  for (final operand in _operands(node.expression)) {
    final target = switch (operand) {
      PrefixedIdentifier(:final prefix) => prefix,
      PropertyAccess(:final realTarget) => realTarget,
      _ => null,
    };
    if (target == null || !isRiverpodAsyncValue(target.staticType)) continue;
    final source = _targetOf(target);
    if (!_isLoadingWithoutValueTest(node.expression, source)) continue;
    final branch = node.thenStatement;
    final statements = branch is Block ? branch.statements : [branch];
    return statements.whereType<ReturnStatement>().any((s) => _isLoader(s.expression)) &&
        !_isValueHandledAround(node, source);
  }
  return false;
}

/// Whether an enclosing branch or an earlier return already dealt with the value of [target].
bool _isValueHandledAround(AstNode node, String target) {
  for (AstNode child = node; child.parent != null; child = child.parent!) {
    final handled = switch (child.parent!) {
      IfStatement(:final expression, :final caseClause, :final elseStatement)
          when child != expression && child != caseClause =>
        _branchesOnValue(expression, caseClause, target, isElse: child == elseStatement),
      IfElement(:final expression, :final caseClause, :final elseElement)
          when child != expression && child != caseClause =>
        _branchesOnValue(expression, caseClause, target, isElse: child == elseElement),
      ConditionalExpression(:final condition) when child != condition => _testsValue(
        condition,
        target,
      ),
      SwitchExpression(:final expression, :final cases) when child != expression =>
        _switchesOnValue(expression, cases.map((arm) => arm.guardedPattern), target),
      Block(:final statements) =>
        statements
            .takeWhile((statement) => statement != child)
            .any((statement) => _returnsForValue(statement, target)),
      _ => false,
    };
    if (handled) return true;
  }
  return false;
}

bool _branchesOnValue(
  Expression expression,
  CaseClause? caseClause,
  String target, {
  required bool isElse,
}) {
  if (_testsValue(expression, target)) return true;
  if (caseClause == null) return false;
  final guard = caseClause.guardedPattern.whenClause?.expression;
  if (guard != null && _testsValue(guard, target)) return true;
  if (_targetOf(expression) != target) return false;
  final alternatives = _alternatives(caseClause.guardedPattern.pattern);
  // The else part is left with no value only when the pattern takes every value.
  return isElse
      ? alternatives.any(_isValuePattern)
      : alternatives.whereType<ObjectPattern>().any(
          (pattern) => pattern.fields.any((f) => _valueMembers.contains(f.effectiveName)),
        );
}

bool _switchesOnValue(Expression scrutinee, Iterable<GuardedPattern> arms, String target) =>
    _testsValue(scrutinee, target) ||
    _targetOf(scrutinee) == target &&
        arms.any((arm) => _alternatives(arm.pattern).any(_isValuePattern));

bool _returnsForValue(Statement statement, String target) => switch (statement) {
  IfStatement(:final expression, :final caseClause, :final thenStatement) =>
    collectNodes<ReturnStatement>(thenStatement).isNotEmpty &&
        _branchesOnValue(expression, caseClause, target, isElse: true),
  SwitchStatement(:final expression, :final members) =>
    collectNodes<ReturnStatement>(statement).isNotEmpty &&
        _switchesOnValue(
          expression,
          members.whereType<SwitchPatternCase>().map((member) => member.guardedPattern),
          target,
        ),
  _ => false,
};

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
