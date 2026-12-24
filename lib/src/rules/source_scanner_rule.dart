import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:flutter_skill_lints/src/additional_lints/pubspec_rule_utils.dart';
import 'package:flutter_skill_lints/src/ast_utils.dart';
import 'package:flutter_skill_lints/src/rules/ui_theme_paths.dart';
part 'source_scanner_rule/source_scanner_source.dart';

typedef ScannerRuleCallback = void Function(
  ScannerRuleReporter reporter,
  SourceScannerContext context,
);

/// ScannerRule enforces a Flutter skill lint contract.
final class ScannerRule extends AnalysisRule {
  ScannerRule({
    required super.name,
    required super.description,
    required this._code,
    required this._scan,
  });

  @override
  LintCode get diagnosticCode => _code;

  final LintCode _code;
  final ScannerRuleCallback _scan;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isGeneratedRuleContext(context)) return;
    registry.addCompilationUnit(this, _SourceScannerVisitor(this, context));
  }

  void scanContext(RuleContext context) {
    _scan(ScannerRuleReporter._(this), SourceScannerContext.fromRuleContext(context));
  }
}

ScannerRule scannerRule({
  required LintCode code,
  required String description,
  required ScannerRuleCallback scan,
}) => ScannerRule(name: code.lowerCaseName, description: description, code: code, scan: scan);

final class ScannerRuleReporter {
  const ScannerRuleReporter._(this._rule);

  final ScannerRule _rule;

  void report(SourceScannerContext context, int lineIndex, int column) {
    final source = context.source;
    final safeLine = lineIndex.clamp(0, source.length - 1);
    final safeColumn = column < 0 ? 0 : column;
    final lineLength = source.original[safeLine].length;
    final offset = source.lineOffsets[safeLine] + safeColumn.clamp(0, lineLength);
    final length = lineLength == 0 ? 1 : (lineLength - safeColumn).clamp(1, lineLength);
    _rule.reportAtOffset(offset, length);
  }

  /// Reports from [offset] to the end of its source line.
  void reportOffset(SourceScannerContext context, int offset) {
    final lineIndex = context.source.lineOffsets.lastIndexWhere((start) => start <= offset);
    report(context, lineIndex, offset - context.source.lineOffsets[lineIndex]);
  }

  void reportNode(SourceScannerContext context, AstNode node) {
    final location = context.unit.lineInfo.getLocation(node.offset);
    report(context, location.lineNumber - 1, location.columnNumber - 1);
  }
}

String sourceClassSignature(SourceScannerContext context, ScannerClassSpan classSpan) {
  final buffer = StringBuffer();
  for (var i = classSpan.start; i <= classSpan.end && i < context.source.length; i++) {
    final line = context.source.masked[i];
    buffer.write(' ');
    buffer.write(line);
    if (line.contains('{')) break;
  }
  return buffer.toString();
}

String sourceLineWindow(SourceScannerContext context, int startLine, int endLine, int maxLines) {
  final end = startLine + maxLines > endLine ? endLine : startLine + maxLines;
  final buffer = StringBuffer();
  for (var i = startLine; i <= end && i < context.source.length; i++) {
    if (i > startLine) buffer.write('\n');
    buffer.write(context.source.masked[i]);
  }
  return buffer.toString();
}

({RegExpMatch match, int column})? sourceWindowMatch(
  SourceScannerContext context,
  int lineIndex,
  RegExp pattern, {
  int maxLines = 6,
}) {
  final end = lineIndex + maxLines > context.source.length
      ? context.source.length
      : lineIndex + maxLines;
  final window = context.source.masked.sublist(lineIndex, end).join('\n');
  final match = pattern.firstMatch(window);
  if (match == null) return null;
  final beforeMatch = window.substring(0, match.start);
  if (beforeMatch.contains('\n')) return null;
  return (match: match, column: beforeMatch.length);
}

int countCharacter(String text, String character) {
  var count = 0;
  for (var i = 0; i < text.length; i++) {
    if (text[i] == character) count++;
  }
  return count;
}

int braceDelta(String line) {
  var delta = 0;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (char == '{') {
      delta++;
    } else if (char == '}') {
      delta--;
    }
  }
  return delta;
}

Iterable<int> directClassMemberLines(
  SourceScannerContext context,
  ScannerClassSpan classSpan,
) sync* {
  var depth = 0;
  var sawClassOpenBrace = false;

  for (var i = classSpan.start; i <= classSpan.end && i < context.source.length; i++) {
    final line = context.source.masked[i];
    if (i > classSpan.start && sawClassOpenBrace && depth == 1) yield i;
    for (var j = 0; j < line.length; j++) {
      final char = line[j];
      if (char == '{') {
        depth++;
        sawClassOpenBrace = true;
      } else if (char == '}') {
        depth--;
      }
    }
  }
}

void reportDirectClassMemberMatches(
  ScannerRuleReporter reporter,
  SourceScannerContext context,
  ScannerClassSpan classSpan,
  RegExp pattern,
) {
  for (final lineIndex in directClassMemberLines(context, classSpan)) {
    final line = context.source.masked[lineIndex];
    final match = pattern.firstMatch(line);
    if (match == null) continue;
    final fieldName = match.group(1);
    final column = fieldName == null ? match.start : line.indexOf(fieldName, match.start);
    reporter.report(context, lineIndex, column);
  }
}

final class _SourceScannerVisitor extends SimpleAstVisitor<void> {
  _SourceScannerVisitor(this.rule, this.ruleContext);

  final ScannerRule rule;
  final RuleContext ruleContext;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    rule.scanContext(ruleContext);
  }
}

final _overrideStaticFuturePattern = RegExp(
  r'^\s*(?:@override\s+)?(?:static\s+)?(?:Future(?:<[^>]+>)?|Stream(?:<[^>]+>)?|void|[A-Za-z_][A-Za-z0-9_<>,? ]*)\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(',
);

final _classClassesPattern = RegExp(r'\bclass\s+([A-Za-z_][A-Za-z0-9_]*)\b');

final _abstractInterfaceFinalPattern = RegExp(r'\babstract\s+(?:interface|final)\s+class\b');

final _designSystemPackagePattern = RegExp(r'(?:^|_)(?:design_system|ui_kit)$');

final _partPattern = RegExp(r'^\s*part\s+of\b');

final _abstractFinalClassPattern = RegExp(r'\babstract\s+final\s+class\b');

final _repositoryDatasourcePattern = RegExp(r'[(,]\s*(?!I)[A-Z]\w*(?:Repository|Datasource)\s+\w+');

final _finalRepositoryDatasourcePattern = RegExp(
  r'\b(?:final\s+)?(?!I)[A-Z]\w*(?:Repository|Datasource)\s+_\w+\s*;',
);

final _classDeclarationLinePattern = RegExp(r'^\s*(?:abstract\s+interface\s+)?class\b');

final _mapStringDynamicPattern = RegExp(r'\bMap\s*<\s*String\s*,\s*dynamic\s*>\s+\w+\s*\(');

final _toJsonFromJsonToMapPattern = RegExp(r'\b(?:toJson|fromJson|toMap)\s*\(');

final _l10nDirectContextL10nColumnPattern = RegExp(r'^\s*\.\s*l10n\s*$');

final _l10nPattern = RegExp(r'^\s*\.\s*l10n\s*\.');

final _contextPattern = RegExp(r'\bcontext\s*$');

final _directContextL10nColumnPattern = RegExp(r'^\s*\.\s*\w');

final _contextL10nL10nEndLinePattern = RegExp(r'\bcontext\s*\.\s*l10n\s*$');

final _contextL10nPattern = RegExp(r'\bcontext\s*\.\s*l10n\s*\.');

final _initialLocationPattern = RegExp(r'''\binitialLocation\s*:\s*r?['"]''');

final _routerRouterGoNamedPattern = RegExp(
  r'''\b(?:_?router|[A-Za-z_]\w*Router\w*)\s*\.\s*(?:goNamed|pushNamed|replaceNamed)\s*(?:<[^>]+>)?\s*\(''',
);

final _routerRouterPushPattern = RegExp(
  r'''\b(?:_?router|[A-Za-z_]\w*Router\w*)\s*\.\s*(?:go|push|replace|pushReplacement)\s*(?:<[^>]+>)?\s*\(\s*r?['"]''',
);

final _goRouterGoNamedPushNamedPattern = RegExp(
  r'''\bGoRouter\s*\.\s*of\s*\([^)]*\)\s*\.\s*(?:goNamed|pushNamed|replaceNamed)\s*(?:<[^>]+>)?\s*\(''',
);

final _goRouterOfStringNavigationPattern = RegExp(
  r'''\bGoRouter\s*\.\s*of\s*\([^)]*\)\s*\.\s*(?:go|push|replace|pushReplacement)\s*(?:<[^>]+>)?\s*\(\s*r?['"]''',
);

final _contextGoNamedPushNamedPattern = RegExp(
  r'''\bcontext\s*\.\s*(?:goNamed|pushNamed|replaceNamed)\s*(?:<[^>]+>)?\s*\(''',
);

final _contextStringNavigationPattern = RegExp(
  r'''\bcontext\s*\.\s*(?:go|push|replace|pushReplacement)\s*(?:<[^>]+>)?\s*\(\s*r?['"]''',
);

final class SourceScannerContext {
  SourceScannerContext._({
    required this.path,
    required this.themePath,
    required this.packageRoot,
    required this.file,
    required this.unit,
    required this.source,
    required this.classes,
    required this.methods,
  });

  factory SourceScannerContext.fromRuleContext(RuleContext context) {
    final unit = context.currentUnit ?? context.definingUnit;
    final cached = _contextCache[unit];
    if (cached != null) return cached;

    final scannerContext = SourceScannerContext._fromUnit(unit, packageRoot: context.package?.root);
    _contextCache[unit] = scannerContext;
    return scannerContext;
  }

  factory SourceScannerContext._fromUnit(RuleContextUnit unit, {Folder? packageRoot}) {
    final source = SourceScannerSource(unit.content);
    final classes = _classes(source);
    final methods = <ScannerMethodSpan>[];
    for (final classSpan in classes) {
      methods.addAll(_methods(source, classSpan));
    }
    final repoRoot = _gitRootPath(unit.file.parent);

    return SourceScannerContext._(
      path: _relativePath(unit.file.path, packageRoot: packageRoot?.path),
      themePath: _relativePath(unit.file.path, packageRoot: repoRoot ?? packageRoot?.path),
      packageRoot: packageRoot,
      file: unit.file,
      unit: unit.unit,
      source: source,
      classes: classes,
      methods: methods,
    );
  }

  static final Expando<SourceScannerContext> _contextCache = Expando<SourceScannerContext>(
    'flutter_skill_lints_source_scanner_context',
  );

  final String path;
  final String themePath;
  final Folder? packageRoot;
  final File file;
  final CompilationUnit unit;
  final SourceScannerSource source;
  final List<ScannerClassSpan> classes;
  final List<ScannerMethodSpan> methods;

  late final List<(int, int)> _widgetPreviewLines = [
    for (final declaration in widgetPreviewDeclarations(unit))
      (
        unit.lineInfo.getLocation(declaration.offset).lineNumber - 1,
        unit.lineInfo.getLocation(declaration.end).lineNumber - 1,
      ),
  ];

  /// Whether [lineIndex] lies inside a resolved `@Preview` declaration.
  bool isWidgetPreviewLine(int lineIndex) =>
      _widgetPreviewLines.any((range) => lineIndex >= range.$1 && lineIndex <= range.$2);

  bool isRedirectWatch(int lineIndex) =>
      source.masked[lineIndex].contains('ref.watch(') && near(lineIndex, 'redirect:', 12);

  int? initStateReadColumn(int lineIndex) => _immediateInitStateReadColumn(this, lineIndex);

  int? stringNavigationColumn(String code, String masked) {
    final patterns = [
      _contextStringNavigationPattern,
      _contextGoNamedPushNamedPattern,
      _goRouterOfStringNavigationPattern,
      _goRouterGoNamedPushNamedPattern,
      _routerRouterPushPattern,
      _routerRouterGoNamedPattern,
      _initialLocationPattern,
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(code);
      if (match == null) continue;
      if (match.start >= masked.length) return null;
      if (masked.substring(match.start, match.end).trim().isNotEmpty) {
        return match.start;
      }
    }
    return null;
  }

  int? directContextL10nColumn(int lineIndex) {
    if (path.contains('/l10n/') || isTestFile) return null;

    final line = source.masked[lineIndex];
    final sameLine = _contextL10nPattern.firstMatch(line);
    if (sameLine != null) return sameLine.start;

    final l10nEndLine = _contextL10nL10nEndLinePattern.firstMatch(line);
    if (l10nEndLine != null &&
        _nextCodeLineStartsWith(lineIndex, _directContextL10nColumnPattern)) {
      return l10nEndLine.start;
    }

    if (!_contextPattern.hasMatch(line)) return null;

    final nextIndex = _nextCodeLineIndex(lineIndex);
    if (nextIndex == null) return null;

    final nextLine = source.masked[nextIndex];
    if (_l10nPattern.hasMatch(nextLine)) return line.indexOf('context');
    if (_l10nDirectContextL10nColumnPattern.hasMatch(nextLine) &&
        _nextCodeLineStartsWith(nextIndex, _directContextL10nColumnPattern)) {
      return line.indexOf('context');
    }

    return null;
  }

  bool isMapDynamicReturn(String line) {
    if (isDataPath) return false;
    if (_toJsonFromJsonToMapPattern.hasMatch(line) || line.contains('RequestBody')) {
      return false;
    }
    return _mapStringDynamicPattern.hasMatch(line);
  }

  bool dispatchesSnackbarFromUi(String line) =>
      line.contains('ScaffoldMessenger.of(') ||
      line.contains('ScaffoldMessenger.maybeOf(') ||
      line.contains('SnackBarUtils.show');

  bool clampsTextScaling(String line) =>
      line.contains('withClampedTextScaling') ||
      line.contains('maxScaleFactor') ||
      line.contains('textScaleFactor:') ||
      line.contains('TextScaler.linear(1');

  bool hasConcreteLayerDependencyLine(String line) {
    if (_classDeclarationLinePattern.hasMatch(line)) {
      return false;
    }
    if (_finalRepositoryDatasourcePattern.hasMatch(line)) {
      return true;
    }
    if (_repositoryDatasourcePattern.hasMatch(line)) {
      return true;
    }
    return false;
  }

  bool isPrivateNamespaceConstructor(ScannerClassSpan classSpan) {
    final text = source.masked.sublist(classSpan.start, classSpan.end + 1).join('\n');
    final annotationStart = classSpan.start - 3 < 0 ? 0 : classSpan.start - 3;
    final leadingText = source.masked.sublist(annotationStart, classSpan.start + 1).join('\n');
    if (leadingText.contains('@freezed') || leadingText.contains('@Freezed')) return false;
    if (!RegExp('${classSpan.name}._\\s*\\(\\s*\\)\\s*;').hasMatch(text)) return false;
    if (_abstractFinalClassPattern.hasMatch(source.masked[classSpan.start])) {
      return false;
    }
    return _namespaceHasOnlyStaticMembers(unit, classSpan.name);
  }

  bool requiresFreezedValueClass(ScannerClassSpan classSpan) {
    if (isTestFile) return false;
    if (classSpan.name.startsWith('_') || classSpan.isNotifier) return false;
    if (_isNeverInstantiatedClass(classSpan)) return false;
    if (_isGeneratedOrPartOfFile) return false;
    if (isDomainPath) return true;
    return isDataModelPath || (isDataPath && classSpan.name.endsWith('Model'));
  }

  bool hasFreezedAnnotation(ScannerClassSpan classSpan) {
    final start = classSpan.start - 8 < 0 ? 0 : classSpan.start - 8;
    for (var i = classSpan.start - 1; i >= start; i--) {
      final line = source.masked[i].trim();
      if (line.isEmpty) continue;
      if (line.startsWith('@freezed') || line.startsWith('@Freezed')) return true;
      if (!line.startsWith('@')) break;
    }
    return false;
  }

  bool hasNearbyAnnotation(int lineIndex, Set<String> names) {
    final start = lineIndex - 8 < 0 ? 0 : lineIndex - 8;
    for (var i = lineIndex - 1; i >= start; i--) {
      final line = source.masked[i].trim();
      if (line.isEmpty) continue;
      if (!line.startsWith('@')) break;
      for (final name in names) {
        if (RegExp('^@${RegExp.escape(name)}\\b').hasMatch(line)) return true;
      }
    }
    return false;
  }

  int firstLine(String needle) {
    for (var i = 0; i < source.length; i++) {
      if (source.masked[i].contains(needle)) return i;
    }
    return 0;
  }

  bool near(int lineIndex, String needle, int distance) {
    final start = lineIndex - distance < 0 ? 0 : lineIndex - distance;
    final end = lineIndex + distance >= source.length ? source.length - 1 : lineIndex + distance;
    for (var i = start; i <= end; i++) {
      if (source.masked[i].contains(needle)) return true;
    }
    return false;
  }

  bool isMutationMethod(String name) =>
      RegExp(r'^(?:create|update|delete|set|reorder|save|add|remove)[A-Z_]?').hasMatch(name);

  int? _nextCodeLineIndex(int lineIndex) {
    for (var i = lineIndex + 1; i < source.length; i++) {
      if (source.masked[i].trim().isNotEmpty) return i;
    }
    return null;
  }

  bool _nextCodeLineStartsWith(int lineIndex, RegExp pattern) {
    final nextIndex = _nextCodeLineIndex(lineIndex);
    return nextIndex != null && pattern.hasMatch(source.masked[nextIndex]);
  }

  bool get isDataPath => path.contains('/data/') || path.contains('/repositories/');
  bool get isDatasourcePath => path.contains('/data/datasources/');
  bool get isDataModelPath => path.contains('/data/models/') || path.contains('/data/model/');
  bool get isRepositoryPath => path.contains('/repositories/');
  bool get isDomainPath => path.contains('/domain/');

  bool get isFeatureWidgetWrongPath =>
      !isTestFile &&
      path.contains('/features/') &&
      path.contains('/widgets/') &&
      !path.contains('/presentation/widgets/');

  bool get isAtomicNoProviderPath =>
      path.contains('/core/widgets/atoms/') ||
      path.contains('/core/widgets/molecules/') ||
      path.contains('/core/widgets/organisms/') ||
      path.contains('/core/widgets/templates/');

  bool get isPresentationWidgetFile {
    final normalized = path.replaceAll('\\', '/');
    return normalized.startsWith('lib/') && normalized.contains('/presentation/widgets/');
  }

  bool get isUiFile {
    final normalized = path.replaceAll('\\', '/');
    return normalized.startsWith('lib/core/widgets/') ||
        normalized.startsWith('lib/core/dialogs/') ||
        normalized.startsWith('lib/core/sheets/') ||
        normalized.contains('/presentation/widgets/') ||
        normalized.contains('/presentation/screens/') ||
        normalized.contains('/presentation/dialogs/') ||
        normalized.contains('/presentation/sheets/');
  }

  bool get isAppRootFile {
    if (isTestFile) return false;
    final normalized = path.replaceAll('\\', '/');
    return normalized == 'lib/main.dart' ||
        normalized.endsWith('/lib/main.dart') ||
        normalized == 'lib/app.dart' ||
        normalized.endsWith('/app.dart') ||
        normalized.endsWith('/app_root.dart');
  }

  bool get isTestFile {
    final normalized = path.replaceAll('\\', '/');
    if (normalized.endsWith('_test.dart')) return true;
    if (normalized.startsWith('lib/')) return false;
    final beforeLib = normalized.split('/lib/').first;
    final segments = beforeLib.split('/');
    return segments.contains('test') || segments.contains('integration_test');
  }

  bool get isThemeDefFile => isThemePath(themePath);

  bool get isUiLibraryFile =>
      path.replaceAll('\\', '/').startsWith('lib/core/widgets/') || _isDesignSystemPackage;

  /// A package named as a design system is the shared library itself, so all of its lib/ counts.
  bool get _isDesignSystemPackage {
    final root = packageRoot;
    if (root == null) return false;
    return _designSystemPackagePattern.hasMatch(packageNameFromPubspec(root) ?? '');
  }

  bool get isKeyRegistryFile {
    final normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.endsWith('/app_widget_keys.dart') ||
        normalized.endsWith('/widget_keys.dart') ||
        normalized.endsWith('/e2e_keys.dart') ||
        normalized.endsWith('/app_keys.dart') ||
        normalized.endsWith('/test_keys.dart') ||
        normalized.endsWith('_keys.dart') ||
        normalized.endsWith('/keys.dart');
  }

  bool get _isGeneratedOrPartOfFile {
    final normalized = path.replaceAll('\\', '/');
    if (normalized.endsWith('.g.dart') || normalized.endsWith('.freezed.dart')) return true;
    return source.masked.any((line) => _partPattern.hasMatch(line));
  }

  /// An `abstract interface class` contract or an `abstract final class` static namespace (keys, codecs, mappers): neither is ever instantiated as a value.
  bool _isNeverInstantiatedClass(ScannerClassSpan classSpan) {
    final line = source.masked[classSpan.start];
    return _abstractInterfaceFinalPattern.hasMatch(line);
  }

  static List<ScannerClassSpan> _classes(SourceScannerSource source) {
    final classes = <ScannerClassSpan>[];
    for (var i = 0; i < source.length; i++) {
      final line = source.masked[i];
      final match = _classClassesPattern.firstMatch(line);
      if (match == null) continue;

      final name = match.group(1) ?? '';
      final signature = StringBuffer(line);
      var start = i;
      var braceDepth = _braceDelta(line);
      var foundOpenBrace = line.contains('{');

      while (!foundOpenBrace && start + 1 < source.length) {
        start++;
        signature.write(' ${source.masked[start]}');
        foundOpenBrace = source.masked[start].contains('{');
        braceDepth += _braceDelta(source.masked[start]);
      }

      var end = start;
      while (foundOpenBrace && braceDepth > 0 && end + 1 < source.length) {
        end++;
        braceDepth += _braceDelta(source.masked[end]);
      }

      final sig = signature.toString();
      classes.add(
        ScannerClassSpan(
          name: name,
          start: i,
          end: end,
          isNotifier:
              name.endsWith('Notifier') ||
              sig.contains(r'extends _$') ||
              sig.contains('extends Notifier') ||
              sig.contains('extends AsyncNotifier'),
        ),
      );
      i = end;
    }
    return classes;
  }

  static List<ScannerMethodSpan> _methods(SourceScannerSource source, ScannerClassSpan classSpan) {
    final methods = <ScannerMethodSpan>[];
    final methodRegex = _overrideStaticFuturePattern;

    for (var i = classSpan.start + 1; i < classSpan.end; i++) {
      final method = _methodAtLine(source, classSpan, i, methodRegex);
      if (method == null) continue;
      methods.add(method);
      i = method.end;
    }
    return methods;
  }

  static ScannerMethodSpan? _methodAtLine(
    SourceScannerSource source,
    ScannerClassSpan classSpan,
    int lineIndex,
    RegExp methodRegex,
  ) {
    final line = source.masked[lineIndex];
    if (line.contains('factory ')) return null;
    final match = methodRegex.firstMatch(line);
    if (match == null) return null;
    final name = match.group(1) ?? '';
    if (_isControlKeyword(name)) return null;
    final end = _methodEnd(source, classSpan.end, lineIndex, line);
    return end == null ? null : ScannerMethodSpan(name: name, start: lineIndex, end: end);
  }

  static int? _methodEnd(SourceScannerSource source, int classEnd, int lineIndex, String line) {
    if (line.contains('=>')) return lineIndex;
    var signatureEnd = lineIndex;
    var braceDepth = _braceDelta(line);
    while (!source.masked[signatureEnd].contains('{') && signatureEnd + 1 < classEnd) {
      // A `;` before any `{` ends a bodyless declaration such as `const Repo(this.remote);`; never extend it over the next member.
      if (source.masked[signatureEnd].trimRight().endsWith(';')) return null;
      signatureEnd++;
      braceDepth += _braceDelta(source.masked[signatureEnd]);
    }
    if (!source.masked[signatureEnd].contains('{')) return null;
    var end = signatureEnd;
    while (braceDepth > 0 && end + 1 <= classEnd) {
      end++;
      braceDepth += _braceDelta(source.masked[end]);
    }
    return end;
  }

  static bool _isControlKeyword(String name) =>
      name == 'if' || name == 'for' || name == 'while' || name == 'switch' || name == 'catch';

  static int _braceDelta(String line) => _count(line, '{') - _count(line, '}');

  static int _count(String text, String char) {
    var count = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] == char) count++;
    }
    return count;
  }

  static String? _gitRootPath(Folder start) {
    Folder? current = start;
    while (current != null) {
      if (current.getChild('.git').exists) return current.path;
      final parent = current.parent;
      if (parent.path == current.path) break;
      current = parent;
    }
    return null;
  }

  static String _relativePath(String path, {String? packageRoot}) {
    final normalized = path.replaceAll('\\', '/');
    if (packageRoot != null && packageRoot.isNotEmpty) {
      var root = packageRoot.replaceAll('\\', '/');
      if (root.endsWith('/')) root = root.substring(0, root.length - 1);
      final prefix = '$root/';
      if (normalized.startsWith(prefix)) {
        return normalized.substring(prefix.length);
      }
    }
    for (final marker in ['/lib/', '/test/', '/test_driver/', '/integration_test/']) {
      final index = normalized.lastIndexOf(marker);
      if (index >= 0) return normalized.substring(index + 1);
    }
    return normalized;
  }
}
