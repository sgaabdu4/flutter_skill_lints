import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/additional_lints/type_checker.dart';
import 'package:flutter_skill_lints/src/ast_utils.dart';
import 'package:flutter_skill_lints/src/rules/smooth_ast.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

final List<ScannerRule> tabSourceRules = [
  /// Tabs that swap one body child rebuild the tab on every visit.
  scannerRule(
    code: const LintCode(
      'tab_host_swaps_child',
      'A tab host that swaps its child rebuilds the tab on every visit.',
      correctionMessage: 'Use StatefulShellRoute.indexedStack or a TabBarView.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description:
        'Flags tab hosts whose body is picked by the tab index, and a plain ShellRoute that '
        'builds bottom tabs.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      for (final body in _swappedBodies(context.unit)) {
        reporter.reportNode(context, body);
      }
      for (final route in _shellRoutesWithBottomTabs(context.unit)) {
        reporter.reportNode(context, route.constructorName);
      }
    },
  ),

  /// Hidden IndexedStack children keep their tickers and listeners.
  scannerRule(
    code: const LintCode(
      'indexed_stack_no_ticker_mode',
      'Hidden IndexedStack children keep their animations and listeners running.',
      correctionMessage: 'Wrap each child in TickerMode(enabled: i == index, child: ...).',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags IndexedStack child widgets that no TickerMode can pause.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      for (final stack in _creations(context.unit, _indexedStack)) {
        for (final child in _childrenWithoutTickerMode(stack)) {
          reporter.reportNode(context, child);
        }
      }
    },
  ),

  /// A swapped-out tab disposes its auto-dispose family, so the next visit fetches again.
  scannerRule(
    code: const LintCode(
      'tab_family_not_cached',
      'This family is disposed when its tab is hidden and fetches again on the next visit.',
      correctionMessage: 'Call ref.keepAlive() in the provider and close the link with a Timer.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description:
        'Flags watches, in a tab body, of an auto-dispose family declared in the same file '
        'without ref.keepAlive.',
    scan: (reporter, context) {
      if (context.isTestFile) return;
      for (final argument in _uncachedTabWatches(context.unit)) {
        reporter.reportNode(context, argument);
      }
    },
  ),
];

const _scaffold = TypeChecker.fromName('Scaffold', packageName: 'flutter');
const _indexedStack = TypeChecker.fromName('IndexedStack', packageName: 'flutter');
const _tickerMode = TypeChecker.fromName('TickerMode', packageName: 'flutter');
const _visibility = TypeChecker.fromName('Visibility', packageName: 'flutter');
const _tabBar = TypeChecker.fromName('TabBar', packageName: 'flutter');
const _tabBarView = TypeChecker.fromName('TabBarView', packageName: 'flutter');
const _tabController = TypeChecker.fromName('TabController', packageName: 'flutter');
const _bottomBars = TypeChecker.any([
  TypeChecker.fromName('NavigationBar', packageName: 'flutter'),
  TypeChecker.fromName('BottomNavigationBar', packageName: 'flutter'),
]);
const _shellRoute = TypeChecker.fromName('ShellRoute', packageName: 'go_router');

bool _creates(InstanceCreationExpression node, TypeChecker checker) {
  final type = node.staticType;
  return type != null && checker.isExactlyType(type);
}

Iterable<InstanceCreationExpression> _creations(AstNode root, TypeChecker checker) =>
    collectNodes<InstanceCreationExpression>(root).where((node) => _creates(node, checker));

Expression? _unwrapChild(Expression? expression) {
  var current = expression?.unParenthesized;
  while (current is InstanceCreationExpression) {
    final child = namedArgumentExpression(current.argumentList, 'child');
    if (child == null) break;
    current = child.unParenthesized;
  }
  return current;
}

Iterable<Expression> _swappedBodies(CompilationUnit unit) sync* {
  for (final scaffold in _creations(unit, _scaffold)) {
    final body = _unwrapChild(namedArgumentExpression(scaffold.argumentList, 'body'));
    final index = switch (body) {
      IndexExpression(:final realTarget, :final index)
          when realTarget.staticType?.isDartCoreList ?? false =>
        index,
      SwitchExpression(:final expression) => expression,
      _ => null,
    };
    if (body == null || index == null) continue;
    if (_isBottomBarIndex(scaffold, index) || _isTabControllerIndex(scaffold, index)) yield body;
  }
}

bool _isBottomBarIndex(InstanceCreationExpression scaffold, Expression index) {
  final slot = namedArgumentExpression(scaffold.argumentList, 'bottomNavigationBar');
  if (slot == null) return false;
  return _creations(slot, _bottomBars).any((bar) {
    final selected =
        (namedArgumentExpression(bar.argumentList, 'selectedIndex') ??
                namedArgumentExpression(bar.argumentList, 'currentIndex'))
            ?.toSource();
    return selected == index.toSource() || selected == '${index.toSource()}.index';
  });
}

bool _isTabControllerIndex(InstanceCreationExpression scaffold, Expression index) {
  final target = switch (index) {
    PrefixedIdentifier(:final prefix, identifier: SimpleIdentifier(name: 'index')) => prefix,
    PropertyAccess(:final realTarget, propertyName: SimpleIdentifier(name: 'index')) => realTarget,
    _ => null,
  };
  final type = target?.staticType;
  return type != null &&
      _tabController.isAssignableFromType(type) &&
      _creations(scaffold, _tabBar).isNotEmpty;
}

Iterable<InstanceCreationExpression> _shellRoutesWithBottomTabs(CompilationUnit unit) =>
    _creations(unit, _shellRoute).where((route) {
      final builders = [
        ?namedArgumentExpression(route.argumentList, 'builder'),
        ?namedArgumentExpression(route.argumentList, 'pageBuilder'),
      ];
      return builders
          .expand((builder) => [builder, ..._localWidgetDeclarations(unit, builder)])
          .any((scope) => _creations(scope, _bottomBars).isNotEmpty);
    });

Iterable<ClassDeclaration> _localWidgetDeclarations(CompilationUnit unit, AstNode root) sync* {
  final classes = unit.declarations.whereType<ClassDeclaration>().toList();
  final built = {
    for (final node in collectNodes<InstanceCreationExpression>(root))
      node.constructorName.type.element,
  };
  for (final declaration in classes) {
    if (!built.contains(declaration.declaredFragment?.element)) continue;
    yield declaration;
    final state = findStateClass(classes, declaration.namePart.typeName.lexeme);
    if (state != null) yield state;
  }
}

List<CollectionElement> _listElements(CompilationUnit unit, Expression? expression) {
  if (expression is ListLiteral) return expression.elements;
  final element = switch (expression) {
    SimpleIdentifier(:final element) => element,
    _ => null,
  };
  final variable = element is PropertyAccessorElement ? element.variable : element;
  if (variable == null) return const [];
  final initializer = collectNodes<VariableDeclaration>(unit)
      .where((node) => node.declaredFragment?.element == variable)
      .firstOrNull
      ?.initializer;
  return initializer is ListLiteral ? initializer.elements : const [];
}

Iterable<Expression> _childrenWithoutTickerMode(InstanceCreationExpression stack) sync* {
  final children = namedArgumentExpression(stack.argumentList, 'children');
  final unit = stack.root;
  if (namedArgumentExpression(stack.argumentList, 'index') == null || unit is! CompilationUnit) {
    return;
  }
  for (final element in _listElements(unit, children)) {
    for (final child in _elementExpressions(element)) {
      if (child is! InstanceCreationExpression) continue;
      if (_isInert(child) || _isPlainLeaf(child) || _hasTickerMode(unit, child, {})) continue;
      yield child;
    }
  }
}

Iterable<Expression> _elementExpressions(CollectionElement? element) sync* {
  switch (element) {
    case Expression():
      yield element.unParenthesized;
    case ForElement(:final body):
      yield* _elementExpressions(body);
    case IfElement(:final thenElement, :final elseElement):
      yield* _elementExpressions(thenElement);
      yield* _elementExpressions(elseElement);
    default:
  }
}

/// Whether [expression], or a child of it, is a TickerMode that can turn its tickers off.
bool _hasTickerMode(CompilationUnit unit, Expression expression, Set<ClassDeclaration> seen) {
  var current = expression.unParenthesized;
  while (current is InstanceCreationExpression) {
    if (_creates(current, _tickerMode)) {
      final enabled = namedArgumentExpression(current.argumentList, 'enabled')?.unParenthesized;
      return enabled != null && !(enabled is BooleanLiteral && enabled.value);
    }
    if (_hidesWithoutTickers(current) || _buildsTickerMode(unit, current, seen)) return true;
    final next = namedArgumentExpression(current.argumentList, 'child');
    if (next == null) return false;
    current = next.unParenthesized;
  }
  return false;
}

/// A hidden Visibility either drops its child or, with maintainState, adds a TickerMode itself.
bool _hidesWithoutTickers(InstanceCreationExpression node) {
  if (!_creates(node, _visibility) || node.constructorName.name != null) return false;
  Expression? argument(String name) =>
      namedArgumentExpression(node.argumentList, name)?.unParenthesized;
  bool isAbsentOr(String name, bool value) {
    final given = argument(name);
    return given == null || given is BooleanLiteral && given.value == value;
  }

  final maintainState = argument('maintainState');
  return !isAbsentOr('visible', true) &&
      isAbsentOr('maintainAnimation', false) &&
      (maintainState is BooleanLiteral && maintainState.value || argument('replacement') == null);
}

/// Whether every build of a widget declared in this file has such a TickerMode.
bool _buildsTickerMode(
  CompilationUnit unit,
  InstanceCreationExpression widget,
  Set<ClassDeclaration> seen,
) {
  final element = widget.constructorName.type.element;
  final classes = unit.declarations.whereType<ClassDeclaration>().toList();
  final declaration = classes
      .where((declaration) => declaration.declaredFragment?.element == element)
      .firstOrNull;
  if (declaration == null || !seen.add(declaration)) return false;
  final state = findStateClass(classes, declaration.namePart.typeName.lexeme);
  final returned = _buildResults(state ?? declaration);
  final result =
      returned.isNotEmpty && returned.every((value) => _hasTickerMode(unit, value, seen));
  seen.remove(declaration);
  return result;
}

List<Expression> _buildResults(ClassDeclaration declaration) {
  final body = declaration.body.members
      .whereType<MethodDeclaration>()
      .where((method) => method.name.lexeme == 'build')
      .firstOrNull
      ?.body;
  return switch (body) {
    ExpressionFunctionBody(:final expression) => [expression],
    BlockFunctionBody(:final block) => [
      for (final statement in collectNodes<ReturnStatement>(block))
        if (statement.thisOrAncestorOfType<FunctionBody>() == body) ?statement.expression,
    ],
    _ => const [],
  };
}

const _leafWidgets = {'Icon', 'SizedBox', 'Text'};

/// A Text, Icon or SizedBox that holds no other widget has nothing to pause.
bool _isPlainLeaf(InstanceCreationExpression node) {
  final element = node.constructorName.type.element;
  return element != null &&
      _leafWidgets.contains(element.name) &&
      isFlutterUiLibraryUri('${element.library?.uri}') &&
      !collectNodes<Expression>(node.argumentList).any((argument) {
        final type = argument.staticType;
        return type is InterfaceType && flutterWidgetChecker.isSuperOf(type.element);
      });
}

const _inertWidgets = {
  'Align',
  'Center',
  'Column',
  'Divider',
  'Icon',
  'Padding',
  'Placeholder',
  'Row',
  'SizedBox',
  'Spacer',
  'Text',
};

bool _isInert(InstanceCreationExpression node) {
  if (!node.isConst) return false;
  return [node, ...collectNodes<InstanceCreationExpression>(node.argumentList)].every((creation) {
    final element = creation.constructorName.type.element;
    final library = element?.library?.uri.toString() ?? '';
    final isWidget = element is InterfaceElement && flutterWidgetChecker.isSuperOf(element);
    return !isWidget ||
        library.startsWith('package:flutter/') && _inertWidgets.contains(element.name);
  });
}

Iterable<AstNode> _tabBodies(CompilationUnit unit) sync* {
  for (final view in _creations(unit, _tabBarView)) {
    yield* _listElements(
      unit,
      namedArgumentExpression(view.argumentList, 'children'),
    ).where((body) => !_localWidgetDeclarations(unit, body).any(_keepsAlive));
  }
  for (final body in _swappedBodies(unit)) {
    if (body is IndexExpression) {
      yield* _listElements(unit, body.realTarget);
    } else if (body is SwitchExpression) {
      yield* body.cases.map((arm) => arm.expression);
    }
  }
}

/// Whether this State keeps its TabBarView page, so hiding the tab disposes nothing.
bool _keepsAlive(ClassDeclaration declaration) {
  final element = declaration.declaredFragment?.element;
  if (element == null ||
      !element.allSupertypes.any(
        (type) =>
            type.element.name == 'AutomaticKeepAliveClientMixin' && isFlutterElement(type.element),
      )) {
    return false;
  }
  final body = declaration.body.members
      .whereType<MethodDeclaration>()
      .where((method) => method.name.lexeme == 'wantKeepAlive')
      .firstOrNull
      ?.body;
  final value = switch (body) {
    ExpressionFunctionBody(:final expression) => expression,
    BlockFunctionBody(block: Block(statements: [ReturnStatement(:final expression)])) => expression,
    _ => null,
  };
  return !(value is BooleanLiteral && !value.value);
}

Set<Expression> _uncachedTabWatches(CompilationUnit unit) => {
  for (final body in _tabBodies(unit))
    for (final scope in [body, ..._localWidgetDeclarations(unit, body)])
      for (final call in collectNodes<MethodInvocation>(scope))
        if (call.methodName.name == 'watch' &&
            isRiverpodLibrary(call.methodName.element?.library) &&
            call.argumentList.arguments.length == 1 &&
            _isUncachedFamily(unit, call.argumentList.arguments.first.argumentExpression))
          call.argumentList.arguments.first.argumentExpression,
};

bool _isUncachedFamily(CompilationUnit unit, Expression provider) {
  Expression? current = provider;
  while (current is MethodInvocation && current.methodName.name == 'select') {
    current = current.target;
  }
  final element = switch (current) {
    FunctionExpressionInvocation(function: SimpleIdentifier(:final element)) => element,
    _ => null,
  };
  final variable = element is PropertyAccessorElement ? element.variable : element;
  if (variable is! TopLevelVariableElement) return false;
  final source = providerSourceElement(variable);
  if (source == null) return false;

  for (final declaration in unit.declarations) {
    final (declared, parameters) = switch (declaration) {
      FunctionDeclaration(:final functionExpression) => (
        declaration.declaredFragment?.element,
        functionExpression.parameters?.parameters.skip(1),
      ),
      ClassDeclaration() => (
        declaration.declaredFragment?.element,
        declaration.body.members
            .whereType<MethodDeclaration>()
            .where((method) => method.name.lexeme == 'build')
            .firstOrNull
            ?.parameters
            ?.parameters,
      ),
      _ => (null, null),
    };
    if (declared != source) continue;
    return (parameters?.isNotEmpty ?? false) &&
        !_isKeptAlive(declared!) &&
        !_mayKeepAlive(declaration);
  }
  return false;
}

bool _isKeptAlive(Element declaration) => declaration.metadata.annotations.any(
  (annotation) => annotation.computeConstantValue()?.getField('keepAlive')?.toBoolValue() ?? false,
);

bool _mayKeepAlive(AstNode declaration) =>
    collectNodes<MethodInvocation>(declaration).any(
      (call) =>
          call.methodName.name == 'keepAlive' ||
          call.target?.toSource() == 'ref' &&
              call.methodName.element?.enclosingElement is ExtensionElement,
    ) ||
    collectNodes<ArgumentList>(declaration).any(
      (list) => list.arguments.any((argument) {
        final expression = argument.argumentExpression;
        return expression is SimpleIdentifier && expression.name == 'ref';
      }),
    );
