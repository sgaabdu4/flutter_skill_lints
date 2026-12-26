import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/line_info.dart';

const ownPlugin = 'flutter_skill_lints';
final _lineComment = RegExp(r'^//+ *ignore:');
final _fileComment = RegExp(r'^// *ignore_for_file:');
final _element = RegExp(
  r'[ \t\r\n]*(?:[tT][yY][pP][eE](?![A-Za-z0-9_])[ \t\r\n]*=[ \t\r\n]*([A-Za-z_]\w*)'
  r'|(?![tT][yY][pP][eE](?![A-Za-z0-9_]))(?:([A-Za-z_]\w*)/)?([A-Za-z_]\w*))'
  r'(?=[ \t,]|$)',
);
final _separator = RegExp(r'[ \t\r\n]*,');

typedef _Ignored = ({String? type, String? plugin, String? name});

/// The line and file ignore comments of one unit, read as the analyzer reads them.
final class IgnoreComments {
  IgnoreComments(ResolvedUnitResult result, this._plugin) : _lines = result.lineInfo {
    for (var token = result.unit.beginToken; ; token = token.next!) {
      for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
        _read(comment, result.content);
      }
      if (token.isEof) return;
    }
  }

  final String _plugin;
  final LineInfo _lines;
  final _onLine = <int, List<_Ignored>>{};
  final _inFile = <_Ignored>[];

  bool hides(Diagnostic diagnostic) {
    final line = _lines.getLocation(diagnostic.offset).lineNumber;
    return [
      ..._inFile,
      ...?_onLine[line],
    ].any((item) => _matches(item, diagnostic.diagnosticCode, _plugin));
  }

  void _read(Token comment, String content) {
    final text = comment.lexeme;
    if (!_lineComment.hasMatch(text) && !_fileComment.hasMatch(text)) return;
    if (text.contains('ignore:')) {
      final location = _lines.getLocation(comment.offset);
      final before = content.substring(
        _lines.getOffsetOfLine(location.lineNumber - 1),
        comment.offset,
      );
      final line = before.trim().isEmpty ? location.lineNumber + 1 : location.lineNumber;
      _onLine.putIfAbsent(line, () => []).addAll(_elements(text));
    } else {
      _inFile.addAll(_elements(text));
    }
  }
}

Iterable<_Ignored> _elements(String comment) sync* {
  var start = comment.indexOf(':') + 1;
  while (true) {
    final element = _element.matchAsPrefix(comment, start);
    if (element == null) return;
    yield (
      type: element.group(1)?.toLowerCase(),
      plugin: element.group(2),
      name: element.group(3)?.toLowerCase(),
    );
    final separator = _separator.matchAsPrefix(comment, element.end);
    if (separator == null) return;
    start = separator.end;
  }
}

bool _matches(_Ignored item, DiagnosticCode code, String plugin) {
  if (item.type != null) {
    return switch (code.type) {
      DiagnosticType.HINT => item.type == 'hint',
      DiagnosticType.LINT => item.type == 'lint',
      DiagnosticType.STATIC_WARNING => item.type == 'warning',
      _ => false,
    };
  }
  if (item.plugin != null && item.plugin != plugin) return false;
  final unique = code.lowerCaseUniqueName;
  return item.name == code.lowerCaseName || item.name == unique.substring(unique.indexOf('.') + 1);
}
