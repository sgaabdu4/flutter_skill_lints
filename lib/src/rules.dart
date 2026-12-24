import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/rules/architecture_extended_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/architecture_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/async_loader_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/avoid_dynamic_except_json_maps.dart';
import 'package:flutter_skill_lints/src/rules/avoid_flutter_host_driver_imports.dart';
import 'package:flutter_skill_lints/src/rules/avoid_legacy_riverpod_apis.dart';
import 'package:flutter_skill_lints/src/rules/avoid_null_bang.dart';
import 'package:flutter_skill_lints/src/rules/avoid_private_widget_classes.dart';
import 'package:flutter_skill_lints/src/rules/avoid_route_param_throw_in_build.dart';
import 'package:flutter_skill_lints/src/rules/avoid_run_zoned_guarded.dart';
import 'package:flutter_skill_lints/src/rules/avoid_shrink_wrap.dart';
import 'package:flutter_skill_lints/src/rules/avoid_silent_repository_null_return.dart';
import 'package:flutter_skill_lints/src/rules/avoid_sync_notifier_state_read.dart';
import 'package:flutter_skill_lints/src/rules/avoid_widget_build_helpers.dart';
import 'package:flutter_skill_lints/src/rules/data_crash_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/dialog_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/flutter_optimization_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/flutter_skill_project_config.dart';
import 'package:flutter_skill_lints/src/rules/freezed_extended_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/freezed_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/guard_context_pop.dart';
import 'package:flutter_skill_lints/src/rules/hive_persistence_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/l10n_contract_rules.dart';
import 'package:flutter_skill_lints/src/rules/layout_diagnostics_rules.dart';
import 'package:flutter_skill_lints/src/rules/material_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/motion_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/notifier_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/persistence_crash_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/presentation_widget_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/riverpod_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/router_extended_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/router_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/runtime_bug_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/services_extended_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/services_mixins_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/smooth_widget_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/state_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/tab_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/test_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/ui_single_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/ui_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/use_context_mounted_after_await.dart';
import 'package:flutter_skill_lints/src/rules/use_ref_invalidate.dart';
import 'package:flutter_skill_lints/src/rules/use_ref_mounted_after_await.dart';
import 'package:flutter_skill_lints/src/rules/use_sealed_freezed_classes.dart';
import 'package:flutter_skill_lints/src/rules/use_unawaited_for_fire_and_forget_futures.dart';
import 'package:flutter_skill_lints/src/rules/value_object_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/widget_preview_rules.dart';

final List<AbstractAnalysisRule> flutterSkillRules = [
  UseRefMountedAfterAwait(),
  UseContextMountedAfterAwait(),
  AvoidLegacyRiverpodApis(),
  AvoidDynamicExceptJsonMaps(),
  AvoidFlutterHostDriverImports(),
  AvoidNullBang(),
  AvoidPrivateWidgetClasses(),
  AvoidWidgetBuildHelpers(),
  AvoidShrinkWrap(),
  GuardContextPop(),
  UseRefInvalidate(),
  UseSealedFreezedClasses(),
  UseUnawaitedForFireAndForgetFutures(),
  AvoidRouteParamThrowInBuild(),
  AvoidRunZonedGuarded(),
  AvoidSilentRepositoryNullReturn(),
  AvoidSyncNotifierStateRead(),
  FlutterSkillProjectConfig(),
  ...riverpodSourceRules,
  ...asyncLoaderSourceRules,
  ...tabSourceRules,
  ...freezedSourceRules,
  ...freezedExtendedSourceRules,
  ...architectureSourceRules,
  ...architectureExtendedSourceRules,
  ...uiSourceRules,
  ...uiSingleSourceRules,
  ...materialSourceRules,
  ...flutterOptimizationSourceRules,
  ...layoutDiagnosticsRules,
  ...stateSourceRules,
  ...routerSourceRules,
  ...routerExtendedSourceRules,
  ...runtimeBugSourceRules,
  ...notifierSourceRules,
  ...servicesMixinsSourceRules,
  ...servicesExtendedSourceRules,
  ...dataCrashSourceRules,
  ...dialogSourceRules,
  ...persistenceCrashSourceRules,
  ...presentationWidgetSourceRules,
  ...widgetPreviewRules,
  ...l10nContractRules,
  ...testSourceRules,
  ...valueObjectSourceRules,
  ...hivePersistenceSourceRules,
  ...smoothWidgetSourceRules,
  ...motionSourceRules,
];
