import 'dart:convert';
import 'dart:io';

import 'package:release_program/release_program.dart' as program;
import 'package:test/test.dart';

import '../../test/support/command_fixture.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await createFixtureDirectory();
    await writeResolvedPackage(root);
  });

  tearDown(() async => root.delete(recursive: true));

  test('the program of a release runs the rules of riverpod_lint', () async {
    await writeFixtureFile(root, 'flutter/lib/widgets.dart', 'void runApp(Object app) {}\n');
    await writeFixtureFile(
      root,
      'flutter/pubspec.yaml',
      'name: flutter\nenvironment:\n  sdk: ^3.13.0\n',
    );
    final packages = [
      for (final (name, folder) in [('fixture', '../'), ('flutter', '../flutter/')])
        {'name': name, 'rootUri': folder, 'packageUri': 'lib/', 'languageVersion': '3.13'},
    ];
    for (final folder in ['', 'flutter/']) {
      await writeFixtureFile(
        root,
        '$folder.dart_tool/package_config.json',
        jsonEncode({
          'configVersion': 2,
          'packages': folder.isEmpty
              ? packages
              : [
                  {...packages.last, 'rootUri': '../'},
                ],
        }),
      );
    }
    await writeFixtureFile(root, 'lib/main.dart', '''
import 'package:flutter/widgets.dart';

class App {}

void main() => runApp(App());

String? shown(Object value) => switch (value) {
  final String? text? => text,
  _ => null,
};
''');
    final rules = program.commandRules();
    final others = rules.keys.where((name) => name.startsWith('riverpod_lint/')).toList();

    expect(others, hasLength(16));
    final report = decodeReport(
      await runFixtureCommand(commandInput([root], rules: others), rules: rules),
    );
    expect(
      [for (final row in reportRows(report, 'findings')) '${row['line']} ${row['rule']}'],
      ['5 riverpod_lint/missing_provider_scope'],
    );
  });

  test('ends with the code of a refused call', () async {
    addTearDown(() => exitCode = 0);

    await program.main(['lib']);

    expect(exitCode, 2);
  });
}
