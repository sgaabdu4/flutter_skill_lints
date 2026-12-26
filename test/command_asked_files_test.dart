import 'dart:io';

import 'package:test/test.dart';

import 'support/command_fixture.dart';

const _bang = 'int first(List<int>? v) => v!.first;\n';
const _entity = 'class Note {\n  const Note(this.text);\n  final String text;\n}\n';
const _model = 'class NoteModel {\n  const NoteModel(this.text);\n  final String text;\n}\n';
const _mapper = """
import '../../domain/entities/note.dart';
import '../models/note_model.dart';

extension NoteMapper on NoteModel {
  Note toEntity() => Note(text);
}
""";

void main() {
  late Directory root;

  setUp(() async {
    root = await createFixtureDirectory();
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/a.dart', _bang);
    await writeFixtureFile(root, 'lib/b.dart', _bang);
  });

  tearDown(() async => root.delete(recursive: true));

  String place(String path) => fixturePath(root, path);

  Future<Map<String, Object?>> report({
    List<String>? files,
    List<String> rules = const ['avoid_null_bang'],
  }) async =>
      decodeReport(await runFixtureCommand(commandInput([root], rules: rules, files: files)));

  test('judges only the asked files', () async {
    final result = await report(files: [place('lib/b.dart')]);

    expect(result['files'], [place('lib/b.dart')]);
    expect(reportRows(result, 'findings').map((row) => row['file']), [place('lib/b.dart')]);
  });

  test('judges an asked part with its library', () async {
    await writeFixtureFile(root, 'lib/whole.dart', "part 'piece.dart';\n$_bang");
    await writeFixtureFile(
      root,
      'lib/piece.dart',
      "part of 'whole.dart';\nint last(List<int>? v) => v!.last;\n",
    );

    final result = await report(files: [place('lib/piece.dart')]);

    expect(reportRows(result, 'findings').map((row) => row['file']), [place('lib/piece.dart')]);
  });

  test('refuses an asked part when an import of its library leads nowhere', () async {
    await writeFixtureFile(root, 'lib/whole.dart', "import 'model.g.dart';\npart 'piece.dart';\n");
    await writeFixtureFile(root, 'lib/piece.dart', "part of 'whole.dart';\n$_bang");

    final whole = await runFixtureCommand(commandInput([root]));
    final asked = await runFixtureCommand(commandInput([root], files: [place('lib/piece.dart')]));

    expect(asked.exitCode, 2);
    expect(asked.err, whole.err);
  });

  test('gives an asked file the findings that it has in a run over the whole root', () async {
    const rules = ['arch_model_missing_to_entity'];
    await writeFixtureFile(root, 'lib/features/note/domain/entities/note.dart', _entity);
    await writeFixtureFile(root, 'lib/features/note/data/models/note_model.dart', _model);
    await writeFixtureFile(root, 'lib/features/note/data/mappers/note_mapper.dart', _mapper);
    final model = place('lib/features/note/data/models/note_model.dart');

    final whole = await report(rules: rules);
    final asked = await report(rules: rules, files: [model]);

    expect(
      reportRows(asked, 'findings'),
      reportRows(whole, 'findings').where((row) => row['file'] == model),
    );
  });

  test('refuses an asked file that no root holds', () async {
    for (final file in [place('lib/missing.dart'), place('pubspec.yaml')]) {
      final result = await runFixtureCommand(commandInput([root], files: [file]));

      expect(result.exitCode, 2);
      expect(result.out, isEmpty);
      expect(result.err, contains('no root holds the Dart file $file'));
    }
  });

  test('refuses an empty list of files and a path that is not absolute', () async {
    final empty = await runFixtureCommand(commandInput([root], files: []));
    final relative = await runFixtureCommand(commandInput([root], files: ['lib/a.dart']));

    expect(empty.err, contains('"files" must name at least one file'));
    expect(relative.err, contains('not an absolute path: "lib/a.dart"'));
  });
}
