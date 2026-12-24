import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/additional_lints/type_checker.dart';
import 'package:flutter_skill_lints/src/rules/smooth_ast.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

final List<ScannerRule> smoothWidgetSourceRules = [
  /// A network image must be decoded at the size it is shown.
  scannerRule(
    code: const LintCode(
      'image_network_no_decode_size',
      'Image.network decodes at full size.',
      correctionMessage:
          'Set cacheWidth or cacheHeight in device pixels. From Flutter 3.50, add '
          'useLogicalCacheSize: true to give logical pixels.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags Image.network without cacheWidth or cacheHeight.',
    scan: (reporter, context) => _report(reporter, context, _fullSizeImages),
  ),

  /// An image whose source changes must keep the old picture until the new one loads.
  scannerRule(
    code: const LintCode(
      'image_switch_no_gapless',
      'This image shows nothing while its changed source loads.',
      correctionMessage: 'Set gaplessPlayback: true.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags an Image whose source reads changing state and omits gaplessPlayback.',
    scan: (reporter, context) => _report(reporter, context, _gappedImages),
  ),

  /// NoTransitionPage is for shell branch roots and redirects.
  scannerRule(
    code: const LintCode(
      'no_transition_page_on_push',
      'A pushed route uses NoTransitionPage.',
      correctionMessage:
          'Use the default page of the platform for a route that opens over another.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags NoTransitionPage on a sub route or on a route that the file pushes.',
    scan: (reporter, context) => _report(reporter, context, _pushedNoTransitionPages),
  ),

  /// A Hero tag must be unique in a route.
  scannerRule(
    code: const LintCode(
      'hero_tag_not_unique',
      'Two Heroes on one screen share a tag.',
      correctionMessage: 'Give each Hero its own tag, with the item id for a list item.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags a constant Hero tag repeated in one widget list or across list items.',
    scan: (reporter, context) => _report(reporter, context, _sharedHeroTags),
  ),

  /// The whole fold header opens the section, not only its icon.
  scannerRule(
    code: const LintCode(
      'fold_header_icon_only',
      'Only the small icon opens this section.',
      correctionMessage: 'Use ExpansionTile, or wrap the whole header row in an InkWell.',
      severity: DiagnosticSeverity.ERROR,
    ),
    description: 'Flags an IconButton that folds a section from a header row with a Text.',
    scan: (reporter, context) => _report(reporter, context, _iconOnlyFoldHeaders),
  ),
];

void _report(
  ScannerRuleReporter reporter,
  SourceScannerContext context,
  Iterable<AstNode> Function(CompilationUnit unit) find,
) {
  if (context.isTestFile) return;
  for (final node in find(context.unit)) {
    final start = node is InstanceCreationExpression ? node.constructorName.offset : node.offset;
    reporter.reportOffset(context, start);
  }
}

Iterable<Construction> _images(CompilationUnit unit) =>
    constructionsIn(unit).where((it) => flutterClassName(it) == 'Image');

Iterable<AstNode> _fullSizeImages(CompilationUnit unit) => [
  for (final image in _images(unit))
    if (image.element.name == 'network' &&
        !_hasValue(image, 'cacheWidth') &&
        !_hasValue(image, 'cacheHeight') &&
        !_isVectorOrIcon(image.arguments.arguments.firstOrNull?.argumentExpression))
      image.node,
];

bool _hasValue(Construction construction, String name) {
  final value = argumentOf(construction, name);
  return value != null && value is! NullLiteral;
}

bool _isVectorOrIcon(Expression? url) {
  final end = switch (url) {
    SimpleStringLiteral(:final value) => value,
    StringInterpolation(elements: [..., InterpolationString(:final value)]) => value,
    _ => '',
  }.toLowerCase();
  return end.endsWith('.svg') || end.endsWith('.ico');
}

const _assetProviderChecker = TypeChecker.any([
  TypeChecker.fromName('AssetImage', packageName: 'flutter'),
  TypeChecker.fromName('ExactAssetImage', packageName: 'flutter'),
  TypeChecker.fromName('AssetBundleImageProvider', packageName: 'flutter'),
]);

Iterable<AstNode> _gappedImages(CompilationUnit unit) {
  final changing = ChangingValues(unit);
  return [
    for (final image in _images(unit))
      if (argumentOf(image, 'gaplessPlayback') == null && argumentOf(image, 'key') == null)
        if (_imageSource(image) case final source? when changing.isWrittenStateRead(source))
          image.node,
  ];
}

/// The argument that picks the picture, unless it is a bundled asset.
Expression? _imageSource(Construction image) {
  final source = switch (image.element.name) {
    'network' || 'file' || 'memory' => image.arguments.arguments.firstOrNull?.argumentExpression,
    'new' => argumentOf(image, 'image'),
    _ => null,
  };
  if (source == null) return null;
  final isAsset = allNodes(source).whereType<Expression>().any((node) {
    final type = node.staticType;
    return type != null && _assetProviderChecker.isAssignableFromType(type);
  });
  return isAsset ? null : source;
}

Iterable<AstNode> _pushedNoTransitionPages(CompilationUnit unit) {
  final pushed = {..._typedSubRoutes(unit), ..._pushedRoutes(unit)};
  return [
    for (final page in constructionsIn(unit))
      if (goRouterClassName(page) == 'NoTransitionPage' &&
          !_isPickedByCondition(page.node) &&
          (_isOnSubRoute(page.node) || _isOnPushedRouteClass(page.node, pushed)))
        page.node,
  ];
}

/// A page chosen at run time, such as one for a wide screen, is not a fixed pushed page.
bool _isPickedByCondition(AstNode page) {
  for (final ancestor in ancestorsOf(page)) {
    if (ancestor is ConditionalExpression ||
        ancestor is IfStatement ||
        ancestor is SwitchExpression ||
        ancestor is SwitchStatement) {
      return true;
    }
    if (ancestor is FunctionBody) {
      final returns = allNodes(ancestor)
          .whereType<ReturnStatement>()
          .where((it) => it.thisOrAncestorOfType<FunctionBody>() == ancestor);
      return returns.length > 1;
    }
  }
  return false;
}

bool _isOnSubRoute(AstNode page) {
  final routes = [
    for (final ancestor in ancestorsOf(page))
      if (constructionOf(ancestor) case final route?
          when const {
            'GoRoute',
            'ShellRoute',
            'StatefulShellBranch',
          }.contains(goRouterClassName(route)))
        route,
  ];
  return routes.length > 1 &&
      goRouterClassName(routes[0]) == 'GoRoute' &&
      argumentOf(routes[0], 'redirect') == null &&
      goRouterClassName(routes[1]) == 'GoRoute';
}

bool _isOnPushedRouteClass(AstNode page, Set<Element> pushed) {
  final method = ancestorsOf(page).whereType<MethodDeclaration>().firstOrNull;
  final declaration = ancestorsOf(page).whereType<ClassDeclaration>().firstOrNull;
  if (method?.name.lexeme != 'buildPage' || declaration == null) return false;
  final redirects = allNodes(declaration)
      .whereType<MethodDeclaration>()
      .any((member) => member.name.lexeme == 'redirect');
  return !redirects && pushed.contains(declaration.declaredFragment?.element);
}

const _typedRouteNames = {'TypedGoRoute', 'TypedRelativeGoRoute'};

/// Route classes that the typed route tree places under another page.
Iterable<Element> _typedSubRoutes(CompilationUnit unit) sync* {
  for (final route in allNodes(unit).whereType<InstanceCreationExpression>()) {
    if (!_typedRouteNames.contains(goRouterClassName(constructionOf(route)))) continue;
    if (!_isUnderTypedPage(route)) continue;
    final type = route.constructorName.type.typeArguments?.arguments.firstOrNull;
    if (type case NamedType(:final element?)) yield element;
  }
}

bool _isUnderTypedPage(AstNode route) {
  for (final ancestor in ancestorsOf(route)) {
    final name = ancestor is Annotation
        ? ancestor.name.name
        : goRouterClassName(constructionOf(ancestor));
    if (name == null || !name.startsWith('Typed')) continue;
    return _typedRouteNames.contains(name);
  }
  return false;
}

/// Route classes that this file opens over the current page.
Iterable<Element> _pushedRoutes(CompilationUnit unit) sync* {
  for (final call in allNodes(unit).whereType<MethodInvocation>()) {
    if (!const {'push', 'pushReplacement'}.contains(call.methodName.name)) continue;
    final target = call.realTarget;
    final route = target == null ? null : constructionOf(target);
    if (route != null) yield route.element.enclosingElement;
  }
}

const _flexNames = {'Row', 'Column', 'Flex', 'Wrap', 'Stack'};
const _hidingNames = {'Visibility', 'Offstage', 'HeroMode'};

Iterable<AstNode> _sharedHeroTags(CompilationUnit unit) {
  final heroes = [
    for (final hero in constructionsIn(unit))
      if (flutterClassName(hero) == 'Hero')
        if (_constantTag(argumentOf(hero, 'tag')) case final tag?) (node: hero.node, tag: tag),
  ];
  return [
    for (final (index, hero) in heroes.indexed)
      if (_repeatsPerItem(hero.node) ||
          heroes
              .take(index)
              .any((earlier) => earlier.tag == hero.tag && _coexist(earlier.node, hero.node)))
        hero.node,
  ];
}

Object? _constantTag(Expression? tag) {
  if (tag is SimpleStringLiteral) return tag.value;
  if (tag is IntegerLiteral) return tag.value;
  final element = switch (tag) {
    SimpleIdentifier(:final element) => element,
    PrefixedIdentifier(:final identifier) => identifier.element,
    _ => null,
  };
  return element is PropertyAccessorElement && element.variable.isConst ? element.variable : null;
}

/// Whether both Heroes are always built together, as children of one flex or stack.
bool _coexist(AstNode first, AstNode second) {
  final firstPath = ancestorsOf(first).toList();
  final shared = ancestorsOf(second).firstWhere(firstPath.contains);
  final path = [
    ...firstPath.takeWhile((node) => node != shared),
    ...ancestorsOf(second).takeWhile((node) => node != shared),
  ];
  return shared is ListLiteral && _isFlexChildren(shared) && path.every(_alwaysBuilds);
}

bool _isFlexChildren(ListLiteral list) {
  final argument = list.parent;
  final owner = argument?.parent?.parent;
  return argument is NamedArgument &&
      argument.name.lexeme == 'children' &&
      owner != null &&
      _flexNames.contains(flutterClassName(constructionOf(owner)));
}

bool _alwaysBuilds(AstNode node) {
  if (node is ArgumentList || node is NamedArgument || node is ListLiteral) return true;
  final construction = constructionOf(node);
  final name = flutterClassName(construction);
  return construction != null && !_hidingNames.contains(name) && name != 'IndexedStack';
}

const _lazyListNames = {'ListView', 'GridView', 'SliverList', 'SliverGrid'};

/// Whether a list builds [hero] once for each item.
bool _repeatsPerItem(AstNode hero) {
  var child = hero;
  for (final ancestor in ancestorsOf(hero)) {
    if (ancestor is IfElement || ancestor is ConditionalExpression) return false;
    if (ancestor is SwitchExpression) return false;
    if (ancestor is ForElement) return ancestor.body == child;
    if (ancestor is FunctionExpression) return _isItemBuilder(ancestor);
    child = ancestor;
  }
  return false;
}

bool _isItemBuilder(FunctionExpression builder) {
  final branches = allNodes(builder.body)
      .any((node) => node is IfStatement || node is SwitchStatement);
  if (branches) return false;
  final argument = builder.parent;
  if (argument is NamedArgument) {
    final owner = argument.parent?.parent;
    return argument.name.lexeme == 'itemBuilder' &&
        owner != null &&
        _lazyListNames.contains(flutterClassName(constructionOf(owner)));
  }
  final owner = argument?.parent;
  return owner != null && flutterClassName(constructionOf(owner)) == 'SliverChildBuilderDelegate';
}

final _foldFlagName = RegExp('expand|collaps|fold', caseSensitive: false);

Iterable<AstNode> _iconOnlyFoldHeaders(CompilationUnit unit) => [
  for (final button in constructionsIn(unit))
    if (flutterClassName(button) == 'IconButton' &&
        _togglesFoldFlag(unit, argumentOf(button, 'onPressed')) &&
        !_namesFullScreen(button) &&
        _sitsInTitleRow(button.node) &&
        !_isCovered(button.node))
      button.node,
];

final _fullScreenName = RegExp('full[ _]?screen|open_?in_?full|zoom', caseSensitive: false);

/// A control named for full screen or zoom opens a view; it does not fold a section.
bool _namesFullScreen(Construction button) {
  final names = [
    argumentOf(button, 'tooltip'),
    argumentOf(button, 'icon'),
    for (final ancestor in ancestorsOf(button.node))
      if (constructionOf(ancestor) case final wrapper?)
        switch (flutterClassName(wrapper)) {
          'Tooltip' => argumentOf(wrapper, 'message'),
          'Semantics' => argumentOf(wrapper, 'label'),
          _ => null,
        },
  ];
  return names.nonNulls.any((name) => _fullScreenName.hasMatch(name.toSource()));
}

bool _togglesFoldFlag(CompilationUnit unit, Expression? callback) {
  final body = switch (callback) {
    FunctionExpression() => callback,
    SimpleIdentifier(:final element?) => _declarationOf(unit, element),
    _ => null,
  };
  return body != null && allNodes(body).whereType<AssignmentExpression>().any(_negatesFoldFlag);
}

AstNode? _declarationOf(CompilationUnit unit, Element element) {
  for (final node in allNodes(unit)) {
    final declared = switch (node) {
      MethodDeclaration() => node.declaredFragment?.element,
      FunctionDeclaration() => node.declaredFragment?.element,
      _ => null,
    };
    if (declared == element) return node;
  }
  return null;
}

bool _negatesFoldFlag(AssignmentExpression assignment) {
  final target = assignment.leftHandSide.toSource();
  if (!_foldFlagName.hasMatch(target)) return false;
  return switch (assignment.rightHandSide) {
    PrefixExpression(:final operator, :final operand) =>
      operator.type == TokenType.BANG && operand.toSource() == target,
    _ => false,
  };
}

bool _sitsInTitleRow(AstNode button) {
  for (final ancestor in ancestorsOf(button)) {
    if (ancestor is FunctionBody) return false;
    if (flutterClassName(constructionOf(ancestor)) != 'Row') continue;
    return constructionsIn(ancestor).any(
      (text) =>
          flutterClassName(text) == 'Text' &&
          !ancestorsOf(text.node)
              .takeWhile((node) => node != ancestor)
              .any((node) => _isPressable(node) || node == button),
    );
  }
  return false;
}

bool _isPressable(AstNode node) {
  final construction = constructionOf(node);
  return construction != null &&
      (argumentOf(construction, 'onPressed') != null || argumentOf(construction, 'onTap') != null);
}

bool _isCovered(AstNode button) => ancestorsOf(button).any((ancestor) {
  final construction = constructionOf(ancestor);
  return construction != null &&
      (argumentOf(construction, 'onTap') != null ||
          flutterClassName(construction) == 'ExpansionTile');
});
