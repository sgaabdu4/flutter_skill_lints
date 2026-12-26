import 'dart:convert';
import 'dart:io';

import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:flutter_skill_lints/src/command/version.dart';

final _paths = PhysicalResourceProvider.INSTANCE.pathContext;
final _sdkVersion = RegExp(r'^(\d+)\.(\d+)\.');
const _keys = {'roots', 'sdk', 'rules', 'files', 'store'};

final class CommandRequest {
  const CommandRequest({
    required this.roots,
    required this.sdk,
    required this.rules,
    this.files,
    this.store,
  });

  final List<String> roots;
  final String sdk;
  final Set<String> rules;

  /// The files to judge, or null for every file of [roots].
  final Set<String>? files;

  /// The folder that keeps what the analyzer computed for the next run.
  final String? store;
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

  final rules = json.containsKey('rules') ? _strings(json, 'rules') : const <String>[];
  if (rules.isEmpty) throw const CommandRefusal('"rules" must name at least one rule');

  final files = json.containsKey('files') ? _strings(json, 'files').map(_absolute).toSet() : null;
  if (files != null && files.isEmpty) {
    throw const CommandRefusal('"files" must name at least one file');
  }

  return CommandRequest(
    roots: ({for (final root in roots) _root(root)}.toList())..sort(),
    sdk: _sdk(sdk),
    rules: rules.toSet(),
    files: files,
    store: json.containsKey('store') ? _store(json['store']) : null,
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
  return root;
}

String _store(Object? value) {
  if (value is! String) throw const CommandRefusal('"store" must be a string');
  final store = _absolute(value);
  if (!Directory(store).existsSync()) throw CommandRefusal('store does not exist: $store');
  return store;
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
  final (knownMajor, knownMinor) = analyzerLanguageVersion;
  if (major > knownMajor || (major == knownMajor && minor > knownMinor)) {
    throw CommandRefusal(
      'Dart SDK $version is newer than this build knows ($knownMajor.$knownMinor)',
    );
  }
  return sdk;
}
