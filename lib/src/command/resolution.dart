import 'dart:io';

import 'package:analyzer/dart/analysis/context_root.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:package_config/package_config.dart';

/// Refuses a context whose imports cannot resolve, which would hide findings.
void requireResolved(ContextRoot context) {
  final config = context.packagesFile;
  if (config == null) {
    throw CommandRefusal(
      'no .dart_tool/package_config.json for root ${context.root.path}; run "dart pub get"',
    );
  }
  for (final package in _packages(File(config.path))) {
    if (!Directory.fromUri(package.root).existsSync()) {
      throw CommandRefusal(
        'package "${package.name}" in ${config.path} has no folder; run "dart pub get"',
      );
    }
  }
}

// The analyzer reads a config it cannot parse as an empty one.
Iterable<Package> _packages(File config) {
  try {
    final packages = PackageConfig.parseString(config.readAsStringSync(), config.uri).packages;
    if (packages.isNotEmpty) return packages;
  } catch (_) {}
  throw CommandRefusal('no package listed in ${config.path}; run "dart pub get"');
}
