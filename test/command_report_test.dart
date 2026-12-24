import 'dart:convert';
import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:flutter_skill_lints/src/command/version.dart';
import 'package:test/test.dart';

import 'support/command_fixture.dart';

const _bang = 'int first(List<int>? v) => v!.first;\n';

void main() {
  late Directory root;

  setUp(() async {
    root = await createFixtureDirectory();
    await writeResolvedPackage(root);
    await writeFixtureFile(root, 'lib/fixture.dart', _bang);
  });

  tearDown(() async => root.delete(recursive: true));

  Future<Map<String, Object?>> report({List<String> rules = const ['avoid_null_bang']}) async =>
      decodeReport(await runFixtureCommand(commandInput([root], rules: rules)));

  List<String> places(Map<String, Object?> report, String key) => [
    for (final row in reportRows(report, key))
      '${(row['file']! as String).substring(root.path.length + 1).replaceAll(r'\', '/')}'
          ':${row['line']}:${row['column']}',
  ];

  test('reports each finding with its place, rule, severity and message', () async {
    final result = await report();

    expect(result.keys, ['format', 'version', 'analyzer', 'roots', 'files', 'findings', 'ignored']);
    expect(result['format'], 1);
    expect(result['version'], packageVersion);
    expect(result['analyzer'], analyzerVersion);
    expect(result['roots'], [root.path]);
    expect(result['files'], [fixturePath(root, 'lib/fixture.dart')]);
    expect(result['ignored'], isEmpty);
    final finding = reportRows(result, 'findings').single;
    expect(finding, {
      'file': fixturePath(root, 'lib/fixture.dart'),
      'line': 1,
      'column': 29,
      'rule': 'avoid_null_bang',
      'severity': 'error',
      'message': isNotEmpty,
    });
  });

  test('reports only the named rules and no analyzer diagnostics', () async {
    await writeFixtureFile(root, 'lib/broken.dart', 'int broken() => missing;\n');

    final result = await report();

    expect(places(result, 'findings'), ['lib/fixture.dart:1:29']);
  });

  test('judges the files and runs nothing when no rule is named', () async {
    for (final input in [
      commandInput([root], rules: []),
      jsonEncode({
        'roots': [root.path],
        'sdk': dartSdk,
      }),
    ]) {
      final result = decodeReport(await runFixtureCommand(input));

      expect(result['files'], [fixturePath(root, 'lib/fixture.dart')]);
      expect(result['findings'], isEmpty);
    }
  });

  test('lists a finding that an ignore comment would hide in both lists', () async {
    await writeFixtureFile(root, 'lib/fixture.dart', '''
// ignore: avoid_null_bang
int a(List<int>? v) => v!.first;
// ignore: flutter_skill_lints/avoid_null_bang
int b(List<int>? v) => v!.first;
int c(List<int>? v) => v!.first; // ignore: avoid_null_bang
int d(List<int>? v) => v!.first;
// ignore: another_plugin/avoid_null_bang
int e(List<int>? v) => v!.first;
''');
    await writeFixtureFile(root, 'lib/bare.dart', '// ignore_for_file: avoid_null_bang\n$_bang');
    await writeFixtureFile(
      root,
      'lib/prefixed.dart',
      '// ignore_for_file: flutter_skill_lints/avoid_null_bang\n$_bang',
    );
    await writeFixtureFile(root, 'lib/typed.dart', '// ignore_for_file: type=lint\n$_bang');

    final result = await report();

    expect(places(result, 'findings'), [
      'lib/bare.dart:2:29',
      'lib/fixture.dart:2:25',
      'lib/fixture.dart:4:25',
      'lib/fixture.dart:5:25',
      'lib/fixture.dart:6:25',
      'lib/fixture.dart:8:25',
      'lib/prefixed.dart:2:29',
      'lib/typed.dart:2:29',
    ]);
    expect(places(result, 'ignored'), [
      'lib/bare.dart:2:29',
      'lib/fixture.dart:2:25',
      'lib/fixture.dart:4:25',
      'lib/fixture.dart:5:25',
      'lib/prefixed.dart:2:29',
      'lib/typed.dart:2:29',
    ]);
  });

  test('gives the same bytes whatever the analysis options files say', () async {
    await writeFixtureFile(root, 'packages/inner/lib/inner.dart', _bang);
    final input = commandInput([root]);
    final without = await runFixtureCommand(input);
    const options = '''
analyzer:
  exclude:
    - "**"
    - "lib/**"
  errors:
    avoid_null_bang: ignore
linter:
  rules:
    avoid_null_bang: false
plugins:
  flutter_skill_lints:
    version: any
    diagnostics:
      avoid_null_bang: false
''';
    await writeFixtureFile(root, 'analysis_options.yaml', options);
    await writeFixtureFile(root, 'lib/analysis_options.yaml', options);
    await writeFixtureFile(root, 'lib/deep/er/analysis_options.yaml', options);
    await writeFixtureFile(root, 'packages/inner/analysis_options.yaml', options);

    final with_ = await runFixtureCommand(input);

    expect(reportRows(decodeReport(with_), 'findings'), hasLength(2));
    expect(with_.out, without.out);
  });

  test('lets a rule that reads the options files see them as they are', () async {
    const rules = ['flutter_skill_project_config'];
    Future<List<Object?>> broken() async => [
      for (final row in reportRows(await report(rules: rules), 'findings')) row['rule'],
    ];
    expect(await broken(), isNot(contains('cfg_strict_analysis')));

    await writeFixtureFile(root, 'analysis_options.yaml', 'linter:\n  rules: []\n');

    expect(await broken(), contains('cfg_strict_analysis'));
  });

  test('reads ignore comments as the analyzer reads them', () async {
    const hiding = [
      '// ignore: avoid_null_bang',
      '//ignore:AVOID_NULL_BANG',
      '/// ignore: avoid_null_bang',
      '// ignore: other, avoid_null_bang',
      '// ignore: avoid_null_bang because',
      '// ignore: flutter_skill_lints/avoid_null_bang',
      '// ignore: other/avoid_null_bang, avoid_null_bang',
      '// ignore: Type = LINT',
      '// ignore: avoid_null_bang,',
    ];
    const showing = [
      '// ignore: other avoid_null_bang',
      '// ignore: avoid_null_bang.',
      '// ignore: Flutter_skill_lints/avoid_null_bang',
      '// ignore: other/avoid_null_bang',
      '// ignore: type=warning',
      '// ignore: type, avoid_null_bang',
      '// ignore : avoid_null_bang',
      '// see ignore: avoid_null_bang',
      '// ignore: , avoid_null_bang',
      '/* ignore: avoid_null_bang */',
      "const s = '// ignore: avoid_null_bang';",
    ];
    final comments = [...hiding, ...showing];
    await writeFixtureFile(
      root,
      'lib/fixture.dart',
      [
        for (final (index, comment) in comments.indexed)
          '$comment\nint f$index(List<int>? v) => v!.first;\n',
      ].join(),
    );
    await writeFixtureFile(root, 'lib/whole.dart', '$_bang///ignore_for_file: avoid_null_bang\n');

    final result = await report();

    expect(
      [for (final row in reportRows(result, 'ignored')) row['line']],
      [for (var index = 0; index < hiding.length; index++) index * 2 + 2],
    );
    expect(reportRows(result, 'findings'), hasLength(comments.length + 1));
  });

  test('judges a part in its library, and a part that no library lists alone', () async {
    await writeFixtureFile(root, 'lib/fixture.dart', "part 'listed.dart';\n$_bang");
    await writeFixtureFile(
      root,
      'lib/listed.dart',
      "part of 'fixture.dart';\nint b(List<int>? v) => v!.first;\n",
    );
    await writeFixtureFile(
      root,
      'lib/orphan.dart',
      "part of 'nowhere.dart';\nint c(List<int>? v) => v!.first;\n",
    );

    final result = await report();

    expect(places(result, 'findings'), [
      'lib/fixture.dart:2:29',
      'lib/listed.dart:2:25',
      'lib/orphan.dart:2:25',
    ]);
  });

  test('judges build and nested packages, and skips hidden folders and other places', () async {
    final outside = await createFixtureDirectory();
    addTearDown(() => outside.delete(recursive: true));
    await writeFixtureFile(outside, 'outside.dart', _bang);
    await writeFixtureFile(
      root,
      'lib/imports_outside.dart',
      "export '${Uri.file(fixturePath(outside, 'outside.dart'))}';\n",
    );
    await writeFixtureFile(root, '.dart_tool/hidden.dart', _bang);
    await writeFixtureFile(root, 'build/built.dart', _bang);
    await writeFixtureFile(root, 'lib/model.g.dart', _bang);
    final nested = Directory(fixturePath(root, 'packages/nested'));
    await writeResolvedPackage(nested, name: 'nested');
    await writeFixtureFile(nested, 'lib/nested.dart', _bang);

    final result = await report();

    expect(result['files'], [
      fixturePath(root, 'build/built.dart'),
      fixturePath(root, 'lib/fixture.dart'),
      fixturePath(root, 'lib/imports_outside.dart'),
      fixturePath(root, 'lib/model.g.dart'),
      fixturePath(root, 'packages/nested/lib/nested.dart'),
    ]);
    expect(places(result, 'findings'), [
      'build/built.dart:1:29',
      'lib/fixture.dart:1:29',
      'packages/nested/lib/nested.dart:1:29',
    ]);
  });

  test('finds the package config of a pub workspace above a member root', () async {
    await writeFixtureFile(root, 'member/lib/member.dart', _bang);
    final member = Directory(fixturePath(root, 'member'));

    final result = decodeReport(await runFixtureCommand(commandInput([member, member])));

    expect(result['roots'], [member.path]);
    expect(result['files'], [fixturePath(root, 'member/lib/member.dart')]);
    expect(reportRows(result, 'findings'), hasLength(1));
  });

  test('judges a nested package that the config above it lists', () async {
    await writeFixtureFile(root, 'member/pubspec.yaml', 'name: member\nresolution: workspace\n');
    await writeFixtureFile(root, 'member/lib/member.dart', _bang);
    await writeFixtureFile(
      root,
      '.dart_tool/package_config.json',
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final (name, rootUri) in [('fixture', '../'), ('member', '../member/')])
            {'name': name, 'rootUri': rootUri, 'packageUri': 'lib/', 'languageVersion': '3.13'},
        ],
      }),
    );

    for (final judged in [root, Directory(fixturePath(root, 'member'))]) {
      final result = decodeReport(await runFixtureCommand(commandInput([judged])));

      expect(reportRows(result, 'findings'), isNotEmpty);
    }
  });

  test('ignores an unresolved pubspec whose folder holds no judged file', () async {
    await writeFixtureFile(root, 'assets/pubspec.yaml', 'name: assets\n');
    await writeFixtureFile(root, '.cache/pubspec.yaml', 'name: cached\n');
    await writeFixtureFile(root, '.cache/lib/cached.dart', _bang);

    final result = await report();

    expect(places(result, 'findings'), ['lib/fixture.dart:1:29']);
  });

  test('gives the same bytes in another root order', () async {
    final other = await createFixtureDirectory();
    addTearDown(() => other.delete(recursive: true));
    await writeResolvedPackage(other, name: 'other');
    await writeFixtureFile(other, 'lib/other.dart', _bang);

    final first = await runFixtureCommand(commandInput([root, other]));
    final second = await runFixtureCommand(commandInput([other, root]));

    expect(second.out, first.out);
    expect(reportRows(decodeReport(first), 'findings'), hasLength(2));
  });

  test('exits 2 with no report when a rule throws', () async {
    final result = await runFixtureCommand(
      commandInput([root], rules: ['throwing_rule']),
      rules: {'throwing_rule': _ThrowingRule()},
    );

    expect(result.exitCode, 2);
    expect(result.out, isEmpty);
    expect(result.err, contains('rule failed on purpose'));
    expect(result.err.trimRight().split('\n'), hasLength(1));
  });

  test('the program reads stdin, writes one line and refuses arguments', () async {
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
}

final class _ThrowingRule extends AnalysisRule {
  _ThrowingRule() : super(name: 'throwing_rule', description: 'Throws.');

  @override
  DiagnosticCode get diagnosticCode => const LintCode('throwing_rule', 'Throws.');

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, _ThrowingVisitor());
  }
}

final class _ThrowingVisitor extends SimpleAstVisitor<void> {
  @override
  void visitCompilationUnit(CompilationUnit node) => throw StateError('rule failed on purpose');
}
