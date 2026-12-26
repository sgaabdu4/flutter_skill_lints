import 'package:analyzer/src/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/src/dart/analysis/file_byte_store.dart';
import 'package:flutter_skill_lints/src/command/contexts.dart';

/// Only the compiled program uses these inner parts of the analyzer, at the version of the lock file.
KeptAnalysis keepAnalysis(String folder) {
  final store = FileByteStore(folder);
  return (
    open: ({required includedPaths, required sdkPath, required resourceProvider}) =>
        AnalysisContextCollectionImpl(
          byteStore: store,
          includedPaths: includedPaths,
          sdkPath: sdkPath,
          resourceProvider: resourceProvider,
        ),
    flush: store.flush,
  );
}
