import 'dart:io';

import 'package:test/test.dart';

import '../bin/flutter_skill_lints.dart' as package_command;
import '../tool/flutter_skill_lints_command.dart' as release_command;
import 'support/command_fixture.dart';

void main() {
  tearDown(() => exitCode = 0);

  for (final (name, start) in [
    ('package', package_command.main),
    ('release', release_command.main),
  ]) {
    test('the command of the $name ends with the code of a refused call', () async {
      await start(['lib']);

      expect(exitCode, 2);
    });
  }

  test('the kept analysis reads a package and writes its work into the folder', () async {
    final root = await createFixtureDirectory();
    addTearDown(() => root.delete(recursive: true));
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/a.dart', 'int one() => 1;\n');
    await Directory(fixturePath(root, 'store')).create();
    await runFixtureCommand(commandInput([root], store: fixturePath(root, 'store')));

    expect(Directory(fixturePath(root, 'store')).listSync(), isNotEmpty);
  });
}
