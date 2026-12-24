import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:flutter_skill_lints/src/command/version.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('the command reports the version in pubspec.yaml', () {
    final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;

    expect(packageVersion, pubspec['version']);
  });

  test('the command reports the analyzer version in pubspec.lock', () {
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;

    expect(analyzerVersion, (packages['analyzer'] as YamlMap)['version']);
  });

  test('the command names the newest language version that the analyzer reads', () {
    final (major, minor) = analyzerLanguageVersion;
    List<String> codes(String version) => [
      for (final error in parseString(
        content: '// @dart=$version\n',
        throwIfDiagnostics: false,
      ).errors)
        error.diagnosticCode.lowerCaseName,
    ];

    expect(codes('$major.$minor'), isEmpty);
    expect(codes('$major.${minor + 1}'), ['invalid_language_version_override']);
  });
}
