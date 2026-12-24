import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/additional_lints/type_checker.dart';
import 'package:flutter_skill_lints/src/rules/runtime_bug_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/smooth_ast.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

final List<ScannerRule> motionSourceRules = [
  /// Android keeps predictive back only without the zoom transition.
  scannerRule(
    code: const LintCode(
      'android_zoom_transition',
      'ZoomPageTransitionsBuilder turns predictive back off on Android.',
      correctionMessage:
          'Map TargetPlatform.android to PredictiveBackPageTransitionsBuilder(), or drop the whole '
          'pageTransitionsTheme.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description:
        'Flags TargetPlatform.android mapped to ZoomPageTransitionsBuilder, and a literal '
        'PageTransitionsTheme builders map without an Android entry.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      for (final entry in allNodes(context.unit).whereType<MapLiteralEntry>()) {
        if (_isAndroid(entry.key) && _isZoomBuilder(entry.value)) {
          reporter.reportOffset(context, entry.offset);
        }
      }
      for (final theme in constructionsIn(context.unit)) {
        if (flutterClassName(theme) != 'PageTransitionsTheme') continue;
        final builders = argumentOf(theme, 'builders');
        if (builders is SetOrMapLiteral && _leavesOutAndroid(builders)) {
          reporter.reportOffset(context, builders.offset);
        }
      }
    },
  ),

  /// AnimatedSwitcher animates only between children of different types or keys.
  scannerRule(
    code: const LintCode(
      'animated_switcher_child_no_key',
      'AnimatedSwitcher cannot tell these children apart.',
      correctionMessage: 'Give each child state a distinct ValueKey.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags AnimatedSwitcher children of one type without distinct keys.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      final changing = ChangingValues(context.unit);
      for (final switcher in constructionsIn(context.unit)) {
        if (flutterClassName(switcher) != 'AnimatedSwitcher') continue;
        final child = argumentOf(switcher, 'child');
        if (child == null) continue;
        final unkeyed = _unkeyedChild(child, changing);
        if (unkeyed != null) reporter.reportOffset(context, unkeyed.offset);
      }
    },
  ),

  /// Animation durations and curves come from motion tokens.
  scannerRule(
    code: const LintCode(
      'motion_literal_not_token',
      'Animation uses a literal duration or a Curves member.',
      correctionMessage: 'Use a Durations or Easing token, or a token of the theme.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags literal Duration and Curves values passed to animations.',
    scan: (reporter, context) {
      if (context.isTestFile || context.isThemeDefFile) return;
      final reportedLines = <int>{};
      for (final literal in _motionLiterals(context.unit)) {
        final line = context.unit.lineInfo.getLocation(literal.offset).lineNumber - 1;
        if (literal is InstanceCreationExpression || literal is DotShorthandConstructorInvocation) {
          if (isUserVisibleDurationTooLong(context, line)) continue;
        }
        final start = literal is InstanceCreationExpression
            ? literal.constructorName.offset
            : literal.offset;
        if (reportedLines.add(line)) reporter.reportOffset(context, start);
      }
    },
  ),

  /// Slide, scale and rotate motion must follow the reduced motion settings.
  scannerRule(
    code: const LintCode(
      'motion_no_reduce_check',
      'This movement ignores the reduced motion settings.',
      correctionMessage:
          'Read MediaQuery.disableAnimationsOf (and MediaQuery.reduceMotionOf from Flutter 3.50), '
          'then show a fade or no motion.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description:
        'Flags a file with a slide, scale or rotation transition that reads no motion setting.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      final moving = constructionsIn(context.unit).where(_moves).firstOrNull;
      if (moving == null || _readsMotionSetting(context.unit)) return;
      reporter.reportOffset(context, moving.node.offset);
    },
  ),
];

const _movingTransitions = {
  'SlideTransition': 'position',
  'ScaleTransition': 'scale',
  'RotationTransition': 'turns',
};

bool _moves(Construction transition) {
  final animationName = _movingTransitions[flutterClassName(transition)];
  if (animationName == null) return false;
  final animation = argumentOf(transition, animationName);
  return animation == null ||
      flutterClassName(constructionOf(animation)) != 'AlwaysStoppedAnimation';
}

final _motionSettingName = RegExp('reduced?motion|disableanimations', caseSensitive: false);

bool _readsMotionSetting(CompilationUnit unit) =>
    allNodes(unit)
        .whereType<SimpleIdentifier>()
        .any((node) => _motionSettingName.hasMatch(node.name));

/// Android falls back to the zoom transition when a builders map leaves it out.
bool _leavesOutAndroid(SetOrMapLiteral builders) {
  final platforms = [
    for (final element in builders.elements)
      element is MapLiteralEntry ? _platformName(element.key) : null,
  ];
  return platforms.isNotEmpty && !platforms.contains(null) && !platforms.contains('android');
}

bool _isAndroid(Expression key) => _platformName(key) == 'android';

String? _platformName(Expression key) {
  final element = switch (key) {
    PrefixedIdentifier(:final identifier) => identifier.element,
    PropertyAccess(:final propertyName) => propertyName.element,
    DotShorthandPropertyAccess(:final propertyName) => propertyName.element,
    _ => null,
  };
  return element?.enclosingElement?.name == 'TargetPlatform' && isFlutterElement(element)
      ? element?.name
      : null;
}

bool _isZoomBuilder(Expression value) =>
    flutterClassName(constructionOf(value)) == 'ZoomPageTransitionsBuilder';

/// The child that leaves the switcher with nothing to animate, if the file proves one.
Expression? _unkeyedChild(Expression child, ChangingValues changing) {
  final branches = _branches(child).toList();
  final widgets = [for (final branch in branches) ?_keyedWidget(branch)];
  if (branches.length == 1) {
    return widgets.length == 1 &&
            widgets.single.key == null &&
            _changesContent(widgets.single.node, changing)
        ? widgets.single.node
        : null;
  }
  for (final (index, widget) in widgets.indexed) {
    final twin = widgets
        .take(index)
        .any((other) => other.node.staticType == widget.node.staticType && other.key == widget.key);
    if (twin) return widget.node;
  }
  return null;
}

const _styleNames = {'color', 'style', 'size'};

/// A new color, style or size of an Icon or Text is not new content to switch to.
bool _changesContent(Expression child, ChangingValues changing) {
  final widget = constructionOf(child);
  if (widget == null || !const {'Icon', 'Text'}.contains(flutterClassName(widget))) {
    return changing.isAnyStateRead(child);
  }
  return widget.arguments.arguments
      .where((it) => it is! NamedArgument || !_styleNames.contains(it.name.lexeme))
      .any((it) => changing.isAnyStateRead(it.argumentExpression));
}

Iterable<Expression> _branches(Expression expression) sync* {
  switch (expression.unParenthesized) {
    case ConditionalExpression(:final thenExpression, :final elseExpression):
      yield* _branches(thenExpression);
      yield* _branches(elseExpression);
    case SwitchExpression(:final cases):
      for (final branch in cases) {
        yield* _branches(branch.expression);
      }
    case final branch:
      yield branch;
  }
}

/// A widget whose key this call fully decides.
({Expression node, String? key})? _keyedWidget(Expression expression) {
  final widget = constructionOf(expression);
  if (widget == null || widget.element.isFactory) return null;
  // An implicitly animated widget animates its own change.
  if (_implicitAnimationChecker.isSuperOf(widget.element.enclosingElement)) return null;
  final forwardsKey = widget.element.formalParameters.any(
    (parameter) => parameter.name == 'key' && parameter is SuperFormalParameterElement,
  );
  if (!forwardsKey && !isFlutterElement(widget.element)) return null;
  return (node: widget.node, key: argumentOf(widget, 'key')?.toSource());
}

const _durationNames = {
  'duration',
  'reverseDuration',
  'transitionDuration',
  'reverseTransitionDuration',
};

const _curveNames = {
  'curve',
  'reverseCurve',
  'switchInCurve',
  'switchOutCurve',
  'sizeCurve',
  'firstCurve',
  'secondCurve',
};

const _animationClasses = {
  'AnimatedSwitcher',
  'AnimatedCrossFade',
  'AnimatedSize',
  'AnimationController',
  'AnimationStyle',
  'CurvedAnimation',
  'CurveTween',
  'PageRouteBuilder',
};

const _animationCalls = {
  'animateTo',
  'animateBack',
  'animateToPage',
  'nextPage',
  'previousPage',
  'ensureVisible',
  'showGeneralDialog',
};

const _implicitAnimationChecker = TypeChecker.fromName(
  'ImplicitlyAnimatedWidget',
  packageName: 'flutter',
);

ArgumentList? _animationArguments(AstNode node) {
  if (node is MethodInvocation) {
    final name = node.methodName;
    return _animationCalls.contains(name.name) && isFlutterElement(name.element)
        ? node.argumentList
        : null;
  }
  final construction = constructionOf(node);
  if (construction == null) return null;
  final owner = construction.element.enclosingElement;
  final isAnimation =
      _implicitAnimationChecker.isSuperOf(owner) ||
      _animationClasses.contains(flutterClassName(construction)) ||
      goRouterClassName(construction) == 'CustomTransitionPage';
  return isAnimation ? construction.arguments : null;
}

/// Literal durations and Curves members inside animation arguments, in source order.
List<Expression> _motionLiterals(CompilationUnit unit) {
  final literals = <Expression>{};
  for (final arguments in allNodes(unit).map(_animationArguments).nonNulls) {
    for (final argument in arguments.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (!_durationNames.contains(name) && !_curveNames.contains(name)) continue;
      for (final node in allNodes(argument.argumentExpression).whereType<Expression>()) {
        if (_isLiteralDuration(node) || _isCurvesMember(node)) literals.add(node);
      }
    }
  }
  return literals.toList()..sort((a, b) => a.offset.compareTo(b.offset));
}

bool _isLiteralDuration(Expression node) {
  final duration = constructionOf(node);
  if (duration == null || duration.element.enclosingElement.name != 'Duration') return false;
  if (duration.element.library.identifier != 'dart:core') return false;
  final values = duration.arguments.arguments.map((argument) => argument.argumentExpression);
  return values.every((value) => value is IntegerLiteral) &&
      values.any((value) => value is IntegerLiteral && value.value != 0);
}

bool _isCurvesMember(Expression node) {
  if (node is! PrefixedIdentifier) return false;
  final owner = node.identifier.element?.enclosingElement;
  return owner is InterfaceElement && owner.name == 'Curves' && isFlutterElement(owner);
}
