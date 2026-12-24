import 'dart:io';

import 'package:analyzer/dart/analysis/context_root.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:package_config/package_config.dart';

final _paths = PhysicalResourceProvider.INSTANCE.pathContext;

/// Refuses a context whose imports cannot resolve, which would hide findings.
void requireResolved(ContextRoot context, List<String> files) {
  final config = context.packagesFile;
  if (config == null) {
    throw CommandRefusal(
      'no .dart_tool/package_config.json for root ${context.root.path}; run "dart pub get"',
    );
  }
  final listed = <String>[];
  for (final package in _packages(File(config.path))) {
    if (!Directory.fromUri(package.root).existsSync()) {
      throw CommandRefusal(
        'package "${package.name}" in ${config.path} has no folder; run "dart pub get"',
      );
    }
    listed.add(_paths.fromUri(package.root));
  }
  for (final folder in {for (final file in files) _paths.dirname(file)}) {
    final package = _packageFolder(folder);
    if (package == null || _hasConfig(package)) continue;
    if (!listed.any((root) => _paths.equals(root, package))) {
      throw CommandRefusal('package at $package is not resolved; run "dart pub get" there');
    }
  }
}

String? _packageFolder(String folder) {
  if (File(_paths.join(folder, 'pubspec.yaml')).existsSync()) return folder;
  final parent = _paths.dirname(folder);
  return parent == folder ? null : _packageFolder(parent);
}

bool _hasConfig(String folder) =>
    File(_paths.join(folder, '.dart_tool', 'package_config.json')).existsSync();

// The analyzer reads a config it cannot parse as an empty one.
Iterable<Package> _packages(File config) {
  try {
    final packages = PackageConfig.parseString(config.readAsStringSync(), config.uri).packages;
    if (packages.isNotEmpty) return packages;
  } catch (_) {}
  throw CommandRefusal('no package listed in ${config.path}; run "dart pub get"');
}
