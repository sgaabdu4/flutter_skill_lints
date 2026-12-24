// The one place that reaches into analyzer internals, so an upgrade has one file to check.
export 'package:analysis_server_plugin/src/registry.dart' show PluginRegistryImpl;
export 'package:analyzer/src/context/packages.dart' show parsePackageConfigJsonFile;
export 'package:analyzer/src/dart/analysis/analysis_context_collection.dart'
    show AnalysisContextCollectionImpl;
export 'package:analyzer/src/dart/analysis/experiments.dart' show ExperimentStatus;
export 'package:analyzer/src/ignore_comments/ignore_info.dart' show IgnoreInfo;
