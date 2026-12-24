import 'dart:io';

import 'package:analyzer/dart/analysis/context_root.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:flutter_skill_lints/src/command/refusal.dart';
import 'package:package_config/package_config.dart';

final _paths = PhysicalResourceProvider.INSTANCE.pathContext;
final _generated = RegExp(r'\.(g|freezed|gr)\.dart$');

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

/// Refuses a unit with a directive that leads nowhere, which would hide findings.
void requireTargets(ResolvedUnitResult unit) {
  for (final directive in unit.unit.directives) {
    switch (directive) {
      case ImportDirective():
        _requireImport(unit.path, directive, directive.libraryImport?.uri);
      case ExportDirective():
        _requireImport(unit.path, directive, directive.libraryExport?.uri);
      case PartDirective(:final partInclude):
        _requirePart(unit.path, partInclude?.uri);
      default:
    }
  }
}

void _requireImport(String path, NamespaceDirective directive, DirectiveUri? selected) {
  // The analysis never reads an unselected file, but its package must still be listed.
  for (final configuration in directive.configurations) {
    final uri = configuration.uri.stringValue ?? '';
    if (uri.startsWith('package:') && configuration.resolvedUri is! DirectiveUriWithSource) {
      throw _unresolved(path, uri);
    }
  }
  if (selected is! DirectiveUriWithRelativeUriString || _exists(selected)) return;
  final uri = selected.relativeUriString;
  // With no source at all, the package of the URI is what is missing.
  if (uri.startsWith('package:') &&
      (selected is! DirectiveUriWithSource || !_generated.hasMatch(uri))) {
    throw _unresolved(path, uri);
  }
  if (_generated.hasMatch(uri)) {
    throw CommandRefusal(
      '$path imports "$uri", but the generated file is missing; run the code generator',
    );
  }
}

void _requirePart(String path, DirectiveUri? part) {
  if (part is! DirectiveUriWithRelativeUriString || _exists(part)) return;
  final uri = part.relativeUriString;
  if (_generated.hasMatch(uri)) {
    throw CommandRefusal('$path: the generated part "$uri" is missing; run the code generator');
  }
  throw CommandRefusal('$path: part "$uri" is missing');
}

bool _exists(DirectiveUri uri) => uri is DirectiveUriWithSource && uri.source.exists();

CommandRefusal _unresolved(String path, String uri) =>
    CommandRefusal('$path imports "$uri", which does not resolve; run "dart pub get"');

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
