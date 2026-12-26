import 'dart:convert';
import 'dart:io';

import 'package:flutter_skill_lints/src/command/plugin_rules.dart';
import 'package:test/test.dart';

import '../tool/flutter_skill_lints_command.dart';
import 'support/command_fixture.dart';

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
    final rules = commandRules();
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

  test('a rule of another plugin keeps its own name and its own ignore comment', () async {
    await writeFixtureFile(root, 'lib/bang.dart', '''
int first(List<int>? v) => v!.first;
// ignore: other/avoid_null_bang
int second(List<int>? v) => v!.first;
// ignore: flutter_skill_lints/avoid_null_bang
int third(List<int>? v) => v!.first;
''');
    final own = pluginRules()['avoid_null_bang']!;
    final report = decodeReport(
      await runFixtureCommand(
        commandInput([root], rules: ['avoid_null_bang', 'other/avoid_null_bang']),
        rules: {'avoid_null_bang': own, 'other/avoid_null_bang': own},
      ),
    );
    List<String> rows(String key) => [
      for (final row in reportRows(report, key)) '${row['line']} ${row['rule']}',
    ];

    expect(rows('findings'), [
      '1 avoid_null_bang',
      '1 other/avoid_null_bang',
      '3 avoid_null_bang',
      '3 other/avoid_null_bang',
      '5 avoid_null_bang',
      '5 other/avoid_null_bang',
    ]);
    expect(rows('ignored'), ['3 other/avoid_null_bang', '5 avoid_null_bang']);
  });
}
