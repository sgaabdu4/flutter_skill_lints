import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';

typedef OpenCollection = AnalysisContextCollection Function({
  required List<String> includedPaths,
  required String sdkPath,
  required ResourceProvider resourceProvider,
});

/// What the analyzer computed, kept in a folder for the next run.
typedef KeptAnalysis = ({OpenCollection open, Future<void> Function() flush});

const _optionsName = 'analysis_options.yaml';

/// Opens [roots] with every analysis options file read as empty, so none can hide a finding.
AnalysisContextCollection openContexts(List<String> roots, String sdk, OpenCollection open) {
  final disk = PhysicalResourceProvider.INSTANCE;
  final files = OverlayResourceProvider(disk);
  final options = _optionsFiles(disk, roots);
  for (final path in options) {
    files.setOverlay(path, content: '', modificationStamp: 0);
  }
  // The constructor reads every options file and keeps the result.
  final collection = open(includedPaths: roots, sdkPath: sdk, resourceProvider: files);
  options.forEach(files.removeOverlay);
  return collection;
}

/// The options files that apply to [roots]: above each one, and in each folder the analyzer enters.
Set<String> _optionsFiles(ResourceProvider disk, List<String> roots) {
  final paths = disk.pathContext;
  final found = <String>{};
  final entered = <String>{};

  void look(String folder) {
    final options = paths.join(folder, _optionsName);
    if (disk.getFile(options).exists) found.add(options);
  }

  void walk(Folder folder) {
    final String target;
    final List<Resource> children;
    try {
      target = folder.resolveSymbolicLinksSync().path;
      children = folder.getChildren();
    } on FileSystemException {
      return;
    }
    // A link back to an enclosing folder would otherwise never end.
    if (!entered.add(target)) return;
    look(folder.path);
    for (final child in children) {
      if (child is Folder && !child.shortName.startsWith('.')) walk(child);
    }
    entered.remove(target);
  }

  for (final root in roots) {
    for (var folder = root; paths.dirname(folder) != folder; folder = paths.dirname(folder)) {
      look(paths.dirname(folder));
    }
    walk(disk.getFolder(root));
  }
  return found;
}
