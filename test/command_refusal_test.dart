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
}
