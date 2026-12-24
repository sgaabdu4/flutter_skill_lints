import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:flutter_skill_lints/src/additional_lints/type_checker.dart';
import 'package:flutter_skill_lints/src/ast_utils.dart';

/// A constructor call in either its long or its dot shorthand form.
typedef Construction = ({Expression node, ConstructorElement element, ArgumentList arguments});

Construction? constructionOf(AstNode node) {
  final (element, arguments) = switch (node) {
    InstanceCreationExpression() => (node.constructorName.element, node.argumentList),
    DotShorthandConstructorInvocation() => (node.constructorName.element, node.argumentList),
    DotShorthandInvocation() => (node.memberName.element, node.argumentList),
    _ => (null, null),
  };
  if (element is! ConstructorElement || arguments == null) return null;
  return (node: node as Expression, element: element, arguments: arguments);
}

/// Every node under [root], in source order.
List<AstNode> allNodes(AstNode root) {
  final collector = _Collector();
  root.accept(collector);
  return collector.nodes;
}

Iterable<Construction> constructionsIn(AstNode root) => allNodes(root).map(constructionOf).nonNulls;

Iterable<AstNode> ancestorsOf(AstNode node) sync* {
  for (var current = node.parent; current != null; current = current.parent) {
    yield current;
  }
}

bool isFlutterElement(Element? element) {
  final uri = element?.library?.identifier;
  return uri != null && isFlutterUiLibraryUri(uri);
}

bool isGoRouterElement(Element? element) =>
    element?.library?.identifier.startsWith('package:go_router/') ?? false;

/// The class name of [construction] when Flutter declares that class.
String? flutterClassName(Construction? construction) {
  if (construction == null || !isFlutterElement(construction.element)) return null;
  return construction.element.enclosingElement.name;
}

String? goRouterClassName(Construction? construction) {
  if (construction == null || !isGoRouterElement(construction.element)) return null;
  return construction.element.enclosingElement.name;
}

Expression? argumentOf(Construction construction, String name) =>
    namedArgumentExpression(construction.arguments, name);

/// The values this file changes while a widget is on screen.
final class ChangingValues {
  ChangingValues(CompilationUnit unit) {
    for (final node in allNodes(unit)) {
      _addStateWrite(node);
      _addHook(node);
    }
  }

  final _stateFields = <Element>{};
  final _writtenHooks = <Element>{};
  final _hooks = <Element>{};
  final _watched = <Element>{};

  /// Whether [expression] reads state that this file writes. Callbacks are not read while building.
  bool isWrittenStateRead(Expression expression) => _reads(expression).any(_isWrittenState);

  /// Like [isWrittenStateRead], also counting `ref.watch` results and `widget.` inputs.
  bool isAnyStateRead(Expression expression) => _reads(expression).any(
    (node) =>
        _isWrittenState(node) ||
        _watched.contains(node.element) ||
        _hooks.contains(node.element) ||
        (node.name == 'widget' && node.parent is PrefixedIdentifier),
  );

  bool _isWrittenState(SimpleIdentifier node) {
    final element = node.element;
    if (element is PropertyAccessorElement) return _stateFields.contains(element.variable);
    return _writtenHooks.contains(element);
  }

  Iterable<SimpleIdentifier> _reads(Expression expression) =>
      allNodes(expression).whereType<SimpleIdentifier>().where(
        (node) =>
            !ancestorsOf(node)
                .takeWhile((ancestor) => ancestor != expression.parent)
                .any((ancestor) => ancestor is FunctionExpression),
      );

  void _addStateWrite(AstNode node) {
    final (target, write) = switch (node) {
      AssignmentExpression() => (node.leftHandSide, node.writeElement),
      PostfixExpression(:final operand, :final writeElement) => (operand, writeElement),
      PrefixExpression(:final operand, :final writeElement) => (operand, writeElement),
      _ => (null, null),
    };
    if (target == null) return;
    final holder = switch (target) {
      PrefixedIdentifier(:final prefix, identifier: SimpleIdentifier(name: 'value')) => prefix,
      PropertyAccess(
        target: final SimpleIdentifier object,
        propertyName: SimpleIdentifier(name: 'value'),
      ) =>
        object,
      _ => null,
    };
    if (holder?.element case final element?) _writtenHooks.add(element);
    if (write is! SetterElement || !_callsSetState(node)) return;
    final owner = write.enclosingElement;
    if (owner is InterfaceElement && flutterStateChecker.isSuperOf(owner)) {
      _stateFields.add(write.variable);
    }
  }

  void _addHook(AstNode node) {
    if (node is! VariableDeclaration) return;
    final element = node.declaredFragment?.element;
    final initializer = node.initializer;
    if (element == null || initializer is! MethodInvocation) return;
    if (initializer.methodName.name == 'useState') _hooks.add(element);
    if (initializer.target case SimpleIdentifier(name: 'ref')
        when initializer.methodName.name == 'watch') {
      _watched.add(element);
    }
  }

  static bool _callsSetState(AstNode node) {
    final method = ancestorsOf(node).whereType<MethodDeclaration>().firstOrNull;
    return method != null &&
        allNodes(method)
            .whereType<MethodInvocation>()
            .any((call) => call.methodName.name == 'setState');
  }
}

final class _Collector extends GeneralizingAstVisitor<void> {
  final nodes = <AstNode>[];

  @override
  void visitNode(AstNode node) {
    nodes.add(node);
    super.visitNode(node);
  }
}
