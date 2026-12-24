import 'dart:convert';
import 'dart:io';

import 'package:flutter_skill_lints/src/command/plugin_rules.dart';
import 'package:test/test.dart';

import '../test/support/command_fixture.dart';

void main() {
  test('the program reads stdin, writes one line and refuses arguments', () async {
    final root = await createFixtureDirectory();
    addTearDown(() => root.delete(recursive: true));
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/fixture.dart', 'int first(List<int>? v) => v!.first;\n');

    Future<(int, String, String)> start(List<String> arguments) async {
      final process = await Process.start(Platform.resolvedExecutable, [
        'run',
        'bin/flutter_skill_lints.dart',
        ...arguments,
      ]);
      process.stdin.write(commandInput([root]));
      await process.stdin.close();
      final out = process.stdout.transform(utf8.decoder).join();
      final err = process.stderr.transform(utf8.decoder).join();
      return (await process.exitCode, await out, await err);
    }

    final (exitCode, out, err) = await start([]);
    expect(exitCode, 0, reason: err);
    expect(out.trimRight().split('\n'), hasLength(1));
    expect(reportRows(jsonDecode(out) as Map<String, Object?>, 'findings'), hasLength(1));

    final (refusedCode, refusedOut, refusedErr) = await start(['--watch']);
    expect(refusedCode, 2);
    expect(refusedOut, isEmpty);
    expect(refusedErr, contains('no arguments'));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the command finds what the plugin reports through dart analyze', () async {
    final app = await createFixtureDirectory();
    addTearDown(() => app.delete(recursive: true));
    final packageRoot = Directory.current.absolute.path;

    await writeFixtureFile(app, 'pubspec.yaml', '''
name: parity
environment:
  sdk: ^3.13.0
dependencies:
  anything: any
dependency_overrides:
  anything:
    path: anything
''');
    await writeFixtureFile(
      app,
      'anything/pubspec.yaml',
      'name: anything\npublish_to: none\nenvironment:\n  sdk: ^3.13.0\n',
    );
    await writeFixtureFile(app, 'analysis_options.yaml', '''
plugins:
  flutter_skill_lints:
    path: $packageRoot
''');
    await writeFixtureFile(app, 'lib/parity.dart', '''
part 'part.dart';

int bang(List<int>? values) => values!.first;

// ignore: flutter_skill_lints/avoid_null_bang
int prefixed(List<int>? values) => values!.first;

// ignore: avoid_null_bang
int bare(List<int>? values) => values!.first;

dynamic untyped(int count) {
  var total = count * 86400;
  if (total == total) {
    throw 'same';
  }
  return total;
}
''');
    await writeFixtureFile(app, 'lib/part.dart', '''
part of 'parity.dart';

class Holder {
  late final String name;
  void run(Object? value) {
    print((value as String)!.length);
  }
}
''');
    await writeFixtureFile(app, 'lib/whole.dart', '''
// ignore_for_file: flutter_skill_lints/avoid_null_bang
int whole(List<int>? values) => values!.first;
''');
    await writeFixtureFile(app, 'lib/model.g.dart', 'int made(List<int>? v) => v!.first;\n');
    await writeFixtureFile(app, 'test/parity_test.dart', 'void main() {\n  var x = 1;\n}\n');

    final pubGet = await Process.run(Platform.resolvedExecutable, [
      'pub',
      'get',
    ], workingDirectory: app.path);
    expect(pubGet.exitCode, 0, reason: '${pubGet.stdout}\n${pubGet.stderr}');

    final analyze = await Process.run(Platform.resolvedExecutable, [
      'analyze',
      '--format=json',
    ], workingDirectory: app.path);
    final analyzeOutput = analyze.stdout as String;
    final diagnostics =
        (jsonDecode(analyzeOutput.substring(analyzeOutput.indexOf('{')))
                as Map<String, Object?>)['diagnostics']!
            as List<Object?>;

    final rules = pluginRules();
    final codes = {
      for (final rule in rules.values)
        for (final code in rule.diagnosticCodes) code.lowerCaseName,
    };
    final report = decodeReport(
      await runFixtureCommand(commandInput([app], rules: rules.keys.toList())),
    );

    final plugin = [
      for (final diagnostic in diagnostics.cast<Map<String, Object?>>())
        if (codes.contains(diagnostic['code'])) _pluginRow(diagnostic),
    ]..sort();
    final hiddenByPrefix = {
      '${fixturePath(app, 'lib/parity.dart')}:6',
      fixturePath(app, 'lib/whole.dart'),
    };
    final expected = [
      for (final row in reportRows(report, 'findings'))
        if (!(row['rule'] == 'avoid_null_bang' &&
            (hiddenByPrefix.contains(row['file']) ||
                hiddenByPrefix.contains('${row['file']}:${row['line']}'))))
          _commandRow(row),
    ]..sort();

    expect(plugin, isNotEmpty, reason: analyzeOutput);
    expect(plugin, expected);
    expect(
      plugin.map((row) => row.split(' ')[1]),
      containsAll(['avoid_null_bang', 'avoid_any_version', 'cfg_strict_analysis']),
    );
    expect(
      reportRows(report, 'ignored').where((row) => row['rule'] == 'avoid_null_bang'),
      hasLength(3),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}

String _pluginRow(Map<String, Object?> diagnostic) {
  final location = diagnostic['location']! as Map<String, Object?>;
  final start = (location['range']! as Map<String, Object?>)['start']! as Map<String, Object?>;
  return '${location['file']}:${start['line']}:${start['column']} ${diagnostic['code']} '
      '${(diagnostic['severity']! as String).toLowerCase()} ${diagnostic['problemMessage']}';
}

String _commandRow(Map<String, Object?> row) =>
    '${row['file']}:${row['line']}:${row['column']} ${row['rule']} ${row['severity']} '
    '${row['message']}';
