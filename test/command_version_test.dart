import 'dart:io';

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
}
