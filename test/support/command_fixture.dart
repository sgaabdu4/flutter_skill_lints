import 'dart:convert';
import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/command/run.dart';

import '../../bin/kept_analysis.dart';

final dartSdk = File(Platform.resolvedExecutable).parent.parent.path;

typedef CommandResult = ({int exitCode, String out, String err});

Future<Directory> createFixtureDirectory() async {
  final directory = await Directory.systemTemp.createTemp('flutter_skill_lints_command_');
  return Directory(await directory.resolveSymbolicLinks());
}

Future<void> writeFixtureFile(Directory root, String path, String content) async {
  final file = File('${root.path}${Platform.pathSeparator}${_native(path)}');
  await file.parent.create(recursive: true);
  await file.writeAsString(content);
}

String fixturePath(Directory root, String path) =>
    '${root.path}${Platform.pathSeparator}${_native(path)}';

Future<void> writeResolvedPackage(Directory root, {String name = 'fixture'}) async {
  await writeFixtureFile(
    root,
    'pubspec.yaml',
    'name: $name\npublish_to: none\nenvironment:\n  sdk: ^3.13.0\n',
  );
  await writeFixtureFile(
    root,
    '.dart_tool/package_config.json',
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {'name': name, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.13'},
      ],
    }),
  );
}

Future<CommandResult> runFixtureCommand(
  String input, {
  Map<String, AbstractAnalysisRule>? rules,
}) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final exitCode = await runCommand(
    utf8.encode(input),
    out: out,
    err: err,
    rules: rules,
    keep: keepAnalysis,
  );
  return (exitCode: exitCode, out: out.toString(), err: err.toString());
}

String commandInput(
  List<Directory> roots, {
  List<String> rules = const ['avoid_null_bang'],
  String? sdk,
  List<String>? files,
  String? store,
}) => jsonEncode({
  'roots': [for (final root in roots) root.path],
  'sdk': sdk ?? dartSdk,
  'rules': rules,
  'files': ?files,
  'store': ?store,
});

Map<String, Object?> decodeReport(CommandResult result) {
  if (result.exitCode != 0) throw StateError('exit ${result.exitCode}: ${result.err}');
  return jsonDecode(result.out) as Map<String, Object?>;
}

List<Map<String, Object?>> reportRows(Map<String, Object?> report, String key) =>
    (report[key]! as List<Object?>).cast<Map<String, Object?>>();

String _native(String path) => path.replaceAll('/', Platform.pathSeparator);
