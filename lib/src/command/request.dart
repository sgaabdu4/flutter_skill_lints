import 'dart:convert';
import 'dart:io';

import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_skill_lints/src/command/analyzer_internals.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';

final _paths = PhysicalResourceProvider.INSTANCE.pathContext;
final _sdkVersion = RegExp(r'^(\d+)\.(\d+)\.');
const _keys = {'roots', 'sdk', 'rules'};

final class CommandRequest {
  const CommandRequest({required this.roots, required this.sdk, required this.rules});

  final List<String> roots;
  final String sdk;
  final Set<String> rules;
}

CommandRequest readRequest(List<int> input) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(input));
  } on FormatException {
    throw const CommandRefusal('stdin is not valid JSON');
  }
  if (json is! Map<String, Object?>) {
    throw const CommandRefusal('stdin must hold one JSON object');
  }
  for (final key in json.keys) {
    if (!_keys.contains(key)) throw CommandRefusal('unknown key "$key"');
  }

  final roots = _strings(json, 'roots');
  if (roots.isEmpty) throw const CommandRefusal('"roots" must name at least one package root');
  final sdk = json['sdk'];
  if (sdk is! String) throw const CommandRefusal('"sdk" must be a string');

  return CommandRequest(
    roots: ({for (final root in roots) _root(root)}.toList())..sort(),
    sdk: _sdk(sdk),
    rules: json.containsKey('rules') ? _strings(json, 'rules').toSet() : const {},
  );
}

List<String> _strings(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw CommandRefusal('"$key" must be a list of strings');
  }
  return value.cast<String>();
}

String _absolute(String path) {
  if (!_paths.isAbsolute(path)) throw CommandRefusal('not an absolute path: ${jsonEncode(path)}');
  return _paths.normalize(path);
}

String _root(String path) {
  final root = _absolute(path);
  if (!Directory(root).existsSync()) throw CommandRefusal('root does not exist: $root');
  _requirePackageConfig(root);
  return root;
}

void _requirePackageConfig(String root) {
  var folder = root;
  while (true) {
    final config = PhysicalResourceProvider.INSTANCE.getFile(
      _paths.join(folder, '.dart_tool', 'package_config.json'),
    );
    if (config.exists) {
      final packages = parsePackageConfigJsonFile(PhysicalResourceProvider.INSTANCE, config);
      if (packages.packages.isNotEmpty) return;
      throw CommandRefusal('no package listed in ${config.path}; run "dart pub get"');
    }
    final parent = _paths.dirname(folder);
    if (parent == folder) {
      throw CommandRefusal('no .dart_tool/package_config.json for root $root; run "dart pub get"');
    }
    folder = parent;
  }
}

String _sdk(String path) {
  final sdk = _absolute(path);
  final versionFile = File(_paths.join(sdk, 'version'));
  if (!versionFile.existsSync() || !Directory(_paths.join(sdk, 'lib', '_internal')).existsSync()) {
    throw CommandRefusal('no Dart SDK at $sdk');
  }
  final version = versionFile.readAsStringSync().trim();
  final match = _sdkVersion.firstMatch(version);
  if (match == null) throw CommandRefusal('no Dart SDK version at $sdk');
  final major = int.parse(match.group(1)!);
  final minor = int.parse(match.group(2)!);
  final known = ExperimentStatus.currentVersion;
  if (major > known.major || (major == known.major && minor > known.minor)) {
    throw CommandRefusal(
      'Dart SDK $version is newer than this build knows (${known.major}.${known.minor})',
    );
  }
  return sdk;
}
