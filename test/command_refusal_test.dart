import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'support/command_fixture.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await createFixtureDirectory();
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/fixture.dart', 'int first(List<int>? v) => v!.first;\n');
  });

  tearDown(() async => root.delete(recursive: true));

  Future<void> expectRefusal(String input, String reason) async {
    final result = await runFixtureCommand(input);

    expect(result.exitCode, 2);
    expect(result.out, isEmpty);
    expect(result.err, contains(reason));
    expect(result.err.trimRight().split('\n'), hasLength(1));
  }

  Map<String, Object?> request() => {
    'roots': [root.path],
    'sdk': dartSdk,
    'rules': ['avoid_null_bang'],
  };

  test('refuses input that is not JSON', () => expectRefusal('{', 'not valid JSON'));

  test('refuses JSON that is not an object', () => expectRefusal('[]', 'one JSON object'));

  test(
    'refuses an unknown key',
    () => expectRefusal(jsonEncode({...request(), 'exclude': <String>[]}), 'unknown key "exclude"'),
  );

  test('refuses a missing key', () => expectRefusal(jsonEncode(request()..remove('sdk')), '"sdk"'));

  test(
    'refuses a list that holds another type',
    () => expectRefusal(
      jsonEncode({
        ...request(),
        'rules': [1],
      }),
      '"rules"',
    ),
  );

  test(
    'refuses an empty root list',
    () => expectRefusal(jsonEncode({...request(), 'roots': <String>[]}), '"roots"'),
  );

  test('refuses an empty or missing rule list', () async {
    for (final input in [
      jsonEncode({...request(), 'rules': <String>[]}),
      jsonEncode(request()..remove('rules')),
    ]) {
      await expectRefusal(input, '"rules" must name at least one rule');
    }
  });

  test(
    'refuses an unknown rule name',
    () => expectRefusal(
      commandInput([root], rules: ['avoid_null_bang', 'no_such_rule']),
      'unknown rule "no_such_rule"',
    ),
  );

  test(
    'refuses a relative root',
    () => expectRefusal(
      jsonEncode({
        ...request(),
        'roots': ['lib'],
      }),
      'not an absolute path',
    ),
  );

  test(
    'refuses a relative SDK path',
    () => expectRefusal(jsonEncode({...request(), 'sdk': 'dart-sdk'}), 'not an absolute path'),
  );

  test(
    'refuses a missing root',
    () => expectRefusal(
      jsonEncode({
        ...request(),
        'roots': [fixturePath(root, 'absent')],
      }),
      'does not exist',
    ),
  );

  test(
    'refuses a missing SDK',
    () => expectRefusal(commandInput([root], sdk: fixturePath(root, 'absent')), 'no Dart SDK'),
  );

  test('refuses an SDK newer than the analyzer knows', () async {
    await writeFixtureFile(root, 'sdk/version', '99.0.0\n');
    await writeFixtureFile(root, 'sdk/lib/_internal/marker', '');

    await expectRefusal(commandInput([root], sdk: fixturePath(root, 'sdk')), 'newer than');
  });

  test('refuses a root without a package config', () async {
    await File(fixturePath(root, '.dart_tool/package_config.json')).delete();

    await expectRefusal(commandInput([root]), 'package_config.json');
  });

  test('refuses a package config that lists no package', () async {
    await writeFixtureFile(root, '.dart_tool/package_config.json', 'broken');

    await expectRefusal(commandInput([root]), 'package_config.json');
  });

  Future<void> writeConfig(String folder, Map<String, String> roots) => writeFixtureFile(
    root,
    '$folder.dart_tool/package_config.json',
    jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final MapEntry(key: name, value: rootUri) in roots.entries)
          {'name': name, 'rootUri': rootUri, 'packageUri': 'lib/', 'languageVersion': '3.13'},
      ],
    }),
  );

  test('refuses a package config that names a folder that does not exist', () async {
    await writeConfig('', {'fixture': '../', 'cleared': '../cleared-1.0.0/'});

    await expectRefusal(commandInput([root]), 'package "cleared"');
    await expectRefusal(commandInput([root]), 'dart pub get');
  });

  test('refuses a nested package config that names a folder that does not exist', () async {
    await writeConfig('nested/', {'nested': '../', 'cleared': '../cleared-1.0.0/'});
    await writeFixtureFile(root, 'nested/lib/nested.dart', 'const none = 0;\n');

    await expectRefusal(commandInput([root]), 'package "cleared"');
  });

  test('refuses a nested package that was never resolved', () async {
    await writeFixtureFile(root, 'example/pubspec.yaml', 'name: example\n');
    await writeFixtureFile(root, 'example/lib/src/example.dart', 'const none = 0;\n');

    await expectRefusal(commandInput([root]), fixturePath(root, 'example'));
    await expectRefusal(commandInput([root]), 'dart pub get');
  });

  Future<void> writeSource(String content, {String path = 'lib/fixture.dart'}) =>
      writeFixtureFile(root, path, content);

  Future<void> expectReport() async {
    final result = await runFixtureCommand(commandInput([root]));

    expect(result.exitCode, 0, reason: result.err);
  }

  for (final directive in ['import', 'export']) {
    test('refuses an $directive of a package that the config does not list', () async {
      await writeSource("$directive 'package:absent/absent.dart';\n");

      await expectRefusal(commandInput([root]), 'package:absent/absent.dart');
      await expectRefusal(commandInput([root]), fixturePath(root, 'lib/fixture.dart'));
      await expectRefusal(commandInput([root]), 'dart pub get');
    });
  }

  test('refuses an import of a library that its package does not have', () async {
    await writeSource("import 'package:fixture/absent.dart';\n");

    await expectRefusal(commandInput([root]), 'package:fixture/absent.dart');
    await expectRefusal(commandInput([root]), 'dart pub get');
  });

  test('refuses a package that the config of a nested package does not list', () async {
    await writeResolvedPackage(Directory(fixturePath(root, 'nested')), name: 'nested');
    await writeSource("import 'package:fixture/fixture.dart';\n", path: 'nested/lib/nested.dart');

    await expectRefusal(commandInput([root]), 'package:fixture/fixture.dart');
  });

  test('refuses a missing import that a part file makes', () async {
    await writeSource("part 'part.dart';\n");
    await writeSource(
      "part of 'fixture.dart';\n\nimport 'package:absent/a.dart';\n",
      path: 'lib/part.dart',
    );

    await expectRefusal(commandInput([root]), 'package:absent/a.dart');
  });

  for (final suffix in ['g', 'freezed', 'gr']) {
    test('refuses a missing .$suffix.dart file that is imported or a part', () async {
      for (final content in [
        "import 'model.$suffix.dart';\n",
        "import 'package:fixture/model.$suffix.dart';\n",
        "part 'model.$suffix.dart';\n",
      ]) {
        await writeSource(content);

        await expectRefusal(commandInput([root]), 'model.$suffix.dart');
        await expectRefusal(commandInput([root]), 'generated');
      }
    });
  }

  test('refuses a missing part file', () async {
    await writeSource("part 'absent.dart';\n");

    await expectRefusal(commandInput([root]), 'part "absent.dart" is missing');
  });

  test('refuses a missing target of the URI that the analysis selects', () async {
    await writeSource("import 'package:fixture/absent.dart' if (dart.library.io) 'there.dart';\n");
    await writeSource('', path: 'lib/there.dart');

    await expectRefusal(commandInput([root]), 'package:fixture/absent.dart');
  });

  test('refuses an unlisted package of a configuration that is not selected', () async {
    await writeSource("import 'there.dart' if (dart.library.nowhere) 'package:absent/a.dart';\n");
    await writeSource('', path: 'lib/there.dart');

    await expectRefusal(commandInput([root]), 'package:absent/a.dart');
  });

  test('judges imports whose unselected configurations name missing files', () async {
    await writeSource('''
import 'dart:io';
import 'package:fixture/there.dart' if (dart.library.io) 'package:fixture/absent.dart';
export 'there.dart' if (dart.library.io) 'absent.g.dart';
''');
    await writeSource('', path: 'lib/there.dart');

    await expectReport();
  });

  test('judges a relative import of a missing file that no generator writes', () async {
    await writeSource("import 'absent.dart';\n");

    await expectReport();
  });
}
