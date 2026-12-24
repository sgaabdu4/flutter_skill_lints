# building-flutter-apps Lint Coverage

This audit covers both plugin surfaces:

- `lib/src/rules/**`: 242 registered `building-flutter-apps` warning rules.
- `lib/src/rules/**`: 251 `building-flutter-apps` diagnostic codes.
- `lib/src/additional_lints/rules/**`: 276 additional diagnostics.
- Total unique diagnostics: 525.

## Full Rule Inventory

Read [building-flutter-apps-lint-inventory.md](building-flutter-apps-lint-inventory.md).

## Image, transition and motion rules

All nine rules report at error severity. They skip test files and generated files,
and they resolve classes, so an app class with the same name is not reported.
Each one reports only what one file proves.

| Rule | Reports | Does not report |
| --- | --- | --- |
| `image_network_no_decode_size` | `Image.network` without `cacheWidth` or `cacheHeight`. `useLogicalCacheSize` alone does nothing in Flutter, so it does not count. | `Image.asset`, `Image.file`, `Image.memory`, `NetworkImage` providers, literal `.svg` and `.ico` URLs. |
| `image_switch_no_gapless` | `Image`, `Image.network`, `.file` or `.memory` without `gaplessPlayback` whose source reads a `State` field written beside `setState`, or a `useState` value that the file writes. | Assets, a chosen `gaplessPlayback: false`, a keyed image, sources that come from parameters, `widget.` or providers. |
| `android_zoom_transition` | A map entry from `TargetPlatform.android` to `ZoomPageTransitionsBuilder`, or a literal `builders:` map of a `PageTransitionsTheme` with entries but none for Android. | A map with spreads, loops or computed keys, and a map or builder held in a variable. |
| `no_transition_page_on_push` | `NoTransitionPage` on a `GoRoute` inside another `GoRoute`, on a typed sub route, or on a route class that the same file pushes. | Shell branch roots, shell route children, top-level routes, redirect routes, pushes from other files, and a page picked by a conditional, `if` or `switch`. |
| `hero_tag_not_unique` | The same constant tag twice under the `children` of one `Row`, `Column`, `Flex`, `Wrap` or `Stack`, or a constant tag built for each item of a list, grid or collection `for`. | Tags on separate screens or branches, computed tags, item builders with an `if`, `PageView`. |
| `animated_switcher_child_no_key` | Branches of one widget type without distinct keys, or one unkeyed widget that reads state. | A child from a variable or method, widgets that do not take `super.key` outside Flutter, implicitly animated children, and an `Icon` or `Text` where only `color`, `style` or `size` changes. |
| `motion_literal_not_token` | A literal `Duration(...)` or a `Curves` member in the duration or curve of an animation, controller, transition page or scroll call. One finding per line. | `Duration.zero`, computed values, springs, theme files, and lines that `user_visible_duration_too_long` reports. |
| `motion_no_reduce_check` | The first `SlideTransition`, `ScaleTransition` or `RotationTransition` of a file that never names `reduceMotion`, `reducedMotion` or `disableAnimations`. | Transitions of an `AlwaysStoppedAnimation`, fades, route transitions of the framework, and a file that reads either setting anywhere. |
| `fold_header_icon_only` | An `IconButton` that negates an expand, collapse or fold flag in a `Row` with a `Text`. | A row under an `onTap` or an `ExpansionTile`, callbacks declared in another file, and a button whose tooltip, label or icon names full screen or zoom. |

## `avoid_frame_deferral` next-frame boundary

`avoid_frame_deferral` reports at error severity. It resolves each use by
element and reports `addPostFrameCallback`, `scheduleFrameCallback`,
`scheduleFrame` and reads of `endOfFrame` when the member comes from
`package:flutter/`, on any binding instance. A method or getter with the same
name in app code, and `PlatformDispatcher.scheduleFrame` from `dart:ui`, are
not reported. Test files and generated files are skipped. `Timer`,
`Future.delayed` and microtasks are not frame calls and stay out of scope.

## `async_value_loader_before_value` reload boundary

`async_value_loader_before_value` reports at error severity. A reload keeps the
old value in an `AsyncLoading`, so a loader chosen first hides it. It reads a
`switch` on a resolved Riverpod `AsyncValue`: an arm for `AsyncLoading()`,
`isLoading: true` or a guard on `isLoading` that shows a loader, before a value
arm. A value arm is `AsyncValue(hasValue: true)`, a `value` pattern that rejects
`null` (`value?`, `!= null` or a non-nullable type), or `_ when x.hasValue`; the
same patterns count on `AsyncLoading`. `AsyncData` does not count, because it
never matches a reload. It also reports `if (x.isLoading) return <loader>` when
neither the condition nor an earlier `if` of the same function tests the value,
directly or through a local. A condition with `!x.isReloading` and
`!x.isRefreshing` covers only the first load and passes. A loader is a Flutter
widget whose class name holds `Loader`, `Loading`, `Skeleton`, `Shimmer`,
`Spinner` or `ProgressIndicator`, also inside single-child wrappers. `.when(` is
left to `async_value_switch_over_when`, which reports every call. Test files are
skipped. Not reported: a loader built by a helper method, a `_` arm with no
`AsyncLoading` arm, a ternary or collection `if` on `isLoading`, a copy of
`isLoading` in a local, and a switch on a record of async values.

## Tab host boundaries

All three rules report at error severity and judge one file at a time.

- `tab_host_swaps_child` reports a `Scaffold` body picked from a `List` or by a
  `switch` on the same expression as the `selectedIndex` or `currentIndex` of
  its `NavigationBar` or `BottomNavigationBar`, or on the `index` of a
  `TabController` when the scaffold builds a `TabBar`. It also reports a plain
  `ShellRoute` whose builder, or a widget of the same file that it builds, holds
  one of those bottom bars. `StatefulShellRoute.indexedStack`, `TabBarView` and
  an `IndexedStack` body pass. Test files are skipped. Not reported: a bar with no index argument, a bar
  inside a widget of another file, a body picked by a conditional or a helper
  method, and a `NavigationRail`.
- `indexed_stack_no_ticker_mode` reports an `IndexedStack` child that is built
  by a constructor and has no `TickerMode`, or only one with `enabled: true`.
  The `TickerMode` can sit under single-child wrappers, or in the build of a
  widget of the same file. A `Text`, `Icon` or `SizedBox` that holds no widget
  passes, as do constant layout widgets. It reads a list literal, or a variable
  of the same file that holds one. Test files are skipped. Not reported: an
  `enabled` value that is wrong for its tab, a stack with no `index`, a list
  built by `map` or `List.generate`, and a child passed in by name or returned by
  a method.
- `tab_family_not_cached` reports a `ref.watch` of an auto-dispose family
  without `ref.keepAlive` in a `TabBarView` child or a swapped tab body. A
  `TabBarView` child passes when a `State` of it mixes in
  `AutomaticKeepAliveClientMixin` and `wantKeepAlive` is not `false`. Test files
  are skipped. The
  provider, the widget and the tab host must be in the same file, because a
  rule cannot read the body of a provider in another file. A provider that
  passes `ref` to a helper or calls an extension method passes, because the
  helper can keep it alive.

## `avoid_small_font_size` text floor

`avoid_small_font_size` reports at error severity. It reports a number under 11
(and above 0) passed as `fontSize` to a resolved Flutter `TextStyle` constructor,
a dot shorthand constructor or `copyWith`. The value is evaluated as a constant,
so `kTiny`, `AppSizes.caption`, `(12)` and `10 + 2` report. It also reports
`apply` when the known size times `fontSizeFactor` plus `fontSizeDelta` is under
11 (a base of 0 or less is clean),
`TextScaler.linear(...)` with a value under 1, and `TextScaler.noScaling` unless
it is compared with `==` or `!=`, passed to `identical` or matched in a switch
pattern. A size read from a variable that is not constant, `null`,
`0` and a same-named class in app code are not reported. The floor is 11 because Flutter's Material 3 `typography.dart` sets `labelSmall`
to 11.0 (and `bodySmall` to 12.0) and Apple's Human Interface Guidelines
(Accessibility) give 11 pt as the iOS minimum. The theme and type scale files
are not exempt: the floor is the rule. Test
files and generated files are skipped. It does not replace `style_raw_token`
and `style_raw_text_style`, which report a raw `fontSize` or a raw `TextStyle` as
a design token miss in app files that are not theme files. A literal under 11 in
a `TextStyle` can report all of them: the token rules say where the value must
live, and this rule says the value is too small.

## Token rule forms

`style_raw_text_style` reports a dot shorthand constructor whose resolved type is
`TextStyle` (`.new(...)`, `.bold(...)`), as well as the `TextStyle(` text.
`style_raw_token` reports a non-zero literal in the dot shorthand forms
`.symmetric`, `.only`, `.all`, `.fromLTRB` and `.circular` when the resolved type
is `EdgeInsets`, `EdgeInsetsGeometry`, `EdgeInsetsDirectional`, `BorderRadius`,
`BorderRadiusGeometry`, `BorderRadiusDirectional`, `Radius` or `SizedBox`, the
same as the named forms, so slots such as `padding:` and `borderRadius:` are
checked. It also reports a literal `fontSize` option on any call other than a
`TextStyle` constructor (a `TextStyle` has its own rule). A zero, a token and
other size options such as `gap` are not reported; an `iconSize` follows the
existing icon size rule.

A theme or token file is judged by Hard Eng's rule, on the path from the repository
root (falling back to the package root outside a Git checkout): a
folder named `theme`, `token`, `color`, `colour` or `palette` (or the plural), a
file whose last name word is one of them, or `tailwind.config.*`.

## `ui_base_control_outside_library` base control boundary

`ui_base_control_outside_library` reports at error severity every Flutter input
control built in a `lib/` file outside the shared library. A class is an input
control when a person presses, types in, picks or toggles it to give the app
input, or when it is a dialog or sheet that asks the person to choose or
confirm; layout, text and image display, theme, animation, scrolling, navigation
bars and tabs, gesture primitives, and entries that only exist inside a reported
control (a dropdown or popup menu item) are not. Buttons, chips, text and search
fields, dropdowns, menus, checkboxes, radios, switches, sliders, segmented
controls, pickers, dialogs, sheets and their action buttons are in. The list is
`uiBaseControlClasses` in the rule; the test
`integration_test/flutter_widget_classes_test.dart` reads every widget class that
Flutter's material and cupertino libraries export and fails on a class that is in
neither that list nor the not-control list, so a new Flutter class has to be
judged. The rule reports the constructor, with its named constructors and type
arguments, a `Chip` only when it is given an `onDeleted` callback, a constructor tear-off, a dot shorthand, a type alias, and a class
that extends or mixes in a control. Only a
constructor that resolves to a Flutter, Material or Cupertino class is reported: a
`styleFrom` call and a project class of the same name are not. The
library is `lib/core/widgets/`, where the Flutter skill puts shared widgets, or the
whole `lib/` of a package whose name ends in `design_system` or `ui_kit`. Test
files are skipped.

## `avoid_conflicting_filled_buttons` filled button boundary

`avoid_conflicting_filled_buttons` reports at error severity, once for each
`Row` or `Wrap` of Flutter. It looks at the `children` list, and through
wrappers that pass a single `child` (such as `Expanded` or `Padding`), for
`FilledButton` and `ElevatedButton` constructors, with their `.icon` and
`.tonal` forms. The fill is the `backgroundColor` of `styleFrom(...)` or
`ButtonStyle(...)`, also inside `WidgetStatePropertyAll` or
`WidgetStateProperty.all`. A button with no `backgroundColor` has the default
fill of its kind: `FilledButton` and `FilledButton.tonal` share one default,
`ElevatedButton` has its own, so `FilledButton` beside `ElevatedButton` is
reported and `FilledButton` beside `FilledButton.tonal` is not. Colours are equal when their constant
values are equal, or when their source text is equal. A style held in a
variable or field of the same file is read through its definition; a style with no
fill and `filledButtonTheme.style` are the default, and a style that cannot be
read skips the button. Two or more fills that differ report at the
`Row` or `Wrap`. The `primary` getter of Flutter's `ColorScheme` (found by its element, so
`scheme.primary` and `cs.primary` count) is the Material 3 default fill of
`FilledButton`, so it does not differ from a default `FilledButton`. It differs
from the default `ElevatedButton` fill (`surfaceContainerLow`). Stated gap: fills from other files are not compared, because such a fill has no
resolved colour. The fills that remain in the group are still compared. Accepted gaps: a
fill from a getter, a function or `copyWith`, and a button in a nested `Row`
(each `Row` is judged alone) are not read. Buttons in a `Column`, buttons in separate rows, outlined and
text buttons, and same-named classes in app code are not reported.

## `avoid_detached_field_toggle` field boundary

`avoid_detached_field_toggle` reports at error severity, at a resolved Flutter
`TextField` or `TextFormField` whose `obscureText` is not the literal `false`.
With no `suffixIcon` or `suffix` in its `decoration`, it looks at the other
children of the `Row`, `Column`, `Wrap` or `Stack` that holds the field (through
wrappers such as `Expanded`). A sibling counts only when it is a control, a widget
with `onPressed`, `onChanged` or `onTap`, and either its own label is "Show" or
"Hide" (also "Show password" and similar), its own icon is an eye icon, or its
callback writes the variable named in `obscureText`. A read of that variable
alone does not count. Plain text, a decorative icon, a submit button, and another
field (with its own suffix toggle) are not reported. When the
decoration has a `suffixIcon` or `suffix`, only a `Text` label that is "Show" or
"Hide" inside it is reported, so an `IconButton` with a tooltip passes.
An unrelated button, a field that is not obscured, a same-named class in app code
and test files are not reported. A toggle placed anywhere other than a sibling in
the same list, and a missing tooltip, are not judged. Accepted gap: a field that sits inside
two or more wrapper widgets before its `Row` or `Column` is not matched to its siblings.

## `avoid_throw` typed-failure boundary

`avoid_throw` reports at error severity. It accepts a statically resolved
subtype of `dart:core Exception`
outside presentation code, including the documented parser `FormatException`
case. A direct throw of the base `Exception`, an `Error` subtype, `dynamic`, or
an untyped value remains a diagnostic. A resolved `dart:core`
`Error.throwWithStackTrace` call follows the same contract for its error
argument, so `Error.throwWithStackTrace('invalid', StackTrace.current)` reports
while a typed `Exception` with a stack does not. Propagating the error and
stack trace caught by the same enclosing catch clause
(`on Object catch (e, s) { Error.throwWithStackTrace(e, s); }`) stays allowed;
an error paired with another stack, or a saved pair passed through helper
parameters, is judged by the error's static type. Same-named APIs outside
`dart:core` are ignored.

Presentation code includes Riverpod notifier methods. A class counts as a
notifier when its resolved supertypes reach `AnyNotifier`, `Notifier`,
`AsyncNotifier` or `StreamNotifier` from `riverpod`, or `StateNotifier`. That
covers `@riverpod` codegen notifiers (`class Form extends _$Form`), whose
generated base extends `$Notifier`, not the hand-written `Notifier`.

A validated Value Object factory under `domain/values/` may throw
`ArgumentError.value(<parameter>, ...)` from an `if` guard whose condition
reads that parameter directly or through a `final` local initialized from it
(`final trimmed = input.trim(); if (trimmed.isEmpty) ...`). The same guard is
allowed in a private static helper of the Value Object class (the skill's
extracted `static double _guard(double v, String unit)`); public or instance
helpers and other thrown values still report. Guards on `var`
locals, reassigned locals, or locals unrelated to the parameter still report,
as do other throws in the factory.

The scoped-provider stub from the Riverpod codegen guidance is allowed: a
top-level function annotated with the resolved `riverpod_annotation`
`@Riverpod(...)` that declares `dependencies:` and whose expression body is
the bare `throw UnimplementedError()`, because it must be overridden before
use. A message argument, `@riverpod` providers, block bodies, other thrown
values, and same-named
non-Riverpod annotations still report.

Typed throws still report in resolved Flutter `Widget`/`State` members, in
closures passed to resolved Flutter widget callbacks, and in methods on
classes that resolve to Riverpod `Notifier`, `AsyncNotifier`, `StreamNotifier`,
or `StateNotifier` types. Direct same-unit top-level function and method
references passed to Flutter widget callbacks are also tracked, including
explicit generic tear-offs. The analyzer cannot prove whether a downstream
caller catches a thrown failure, follow
callback variables or references across files, or discover every UI call
graph. Unknown and dynamically typed values therefore remain diagnostics
rather than being inferred as recoverable.

## State, async and lifecycle contract

These rules report as `ERROR` and follow `state-management-lifecycle.md`,
`state-management/async-mutations.md` and `common-patterns.md`:

- `use_ref_mounted_after_await` and `use_context_mounted_after_await` share one
  flow-sensitive scanner. It tracks guards through nested `if`/`try`/`catch`,
  loops, expression bodies and async widget callbacks. A captured
  `context.mounted` guard protects `context`. `State.context` is resolved as a
  getter, so it still needs `mounted`. Pure `mounted` guard suffixes, including
  enum `==`/`!=` checks, are accepted.
- `avoid_mounted_check_in_finally` and `avoid_only_rethrow` report as `ERROR`.
- `notifier_ensure_deps` accepts a direct resolved `ref.read(...)` for a
  dependency or a direct call through a synchronous same-class helper whose
  expression body is that read. Helper calls after suspension still require a
  mounted guard. `require_atomic_async_updates` accepts a resolved `!ref.mounted`
  guard.
- `avoid_only_rethrow` owns rethrow-only catches, datasources included: it
  flags only the last catch clause whose body is only `rethrow`, because an
  earlier one keeps its error type out of a later catch. `data_log_rethrow`
  flags data-layer catches whose body is only reporting calls followed by
  `rethrow`. A reporting call is a
  resolved `print` (`dart:core`), `log` (`dart:developer`) or Flutter
  `debugPrint`, or any call that receives the caught error or stack trace.
  Translation, rollback and local-first recovery catches stay allowed, and the
  two rules never report the same catch.
- `state_raw_error_to_string` flags a String `error:` argument built from a
  resolved catch exception or stack trace, or from `.toString()` on a
  non-String. `state_freezed_nullable_error` flags `String`/`String?` fields and
  redirecting-factory parameters named like `error` in `*State` classes,
  whether or not they use Freezed. Flutter `State<T>` subclasses are excluded by
  resolved supertype. The class-name suffix is the only single-file
  notifier-state classifier.
- `riverpod_event_counter_signal_forbidden` also resolves `@riverpod` classes and
  functions by their generated provider name.
- `notifier_local_dependency_cache` flags notifier fields typed as a
  repository, service or datasource. It also flags fields that cache a resolved
  `ref.read(...)` of a dependency type. Constructing a client directly is not a
  provider-read cache.
- `notifier_watch_method` flags resolved `ref.watch` and `ref.listen` in any
  non-static notifier method other than `build`.
- `widget_calls_notifier_teardown_after_await` also flags `.go(context)` and
  `context.go(...)` after an awaited notifier mutation in the same widget block.
  Screens self-navigate from the observed state. Push, `goBranch` and `go` after
  an awaited modal stay allowed.

## Existing Coverage

Core skill rules already covered before this pass:

- Riverpod/codegen: `avoid_legacy_riverpod_apis`, `riverpod_read_init_state`,
  `riverpod_service_locator`, `riverpod_manual_provider`,
  `riverpod_generated_provider_alias`, `riverpod_widget_ref_outside_widget`,
  `riverpod_consumer_state_derived_cache`, `riverpod_watch_no_select`,
  `riverpod_select_arrow_syntax`, `riverpod_mutation_experimental_warning`,
  `riverpod_mutation_top_level`, `riverpod_mutation_ref_read`,
  `async_value_switch_over_when`,
  `riverpod_auto_dispose_keepalive_dependencies`,
  `riverpod_keepalive_family`, `use_ref_invalidate`.
- Async safety: `use_ref_mounted_after_await`,
  `use_context_mounted_after_await`, `async_context_mounted_style`,
  `avoid_sync_notifier_state_read`,
  `use_unawaited_for_fire_and_forget_futures`.
- Notifiers: `avoid_silent_repository_null_return`, `notifier_ensure_deps`,
  `notifier_watch_method`, `notifier_stored_ref_field`.
- Freezed/serialization: `use_sealed_freezed_classes`,
  `freezed_per_class_explicit_to_json`, `freezed_to_json_with_from_json`,
  `freezed_legacy_when_map`, `use_freezed_instead_of_immutable`,
  `freezed_one_class_per_file`, `dart_static_namespace`.
- Architecture: `arch_domain_import`, `arch_storage_sdk_import`, `arch_domain_serialization`,
  `arch_interface_contract`, `arch_concrete_dependency`,
  `arch_repository_inline_entity_mapping`,
  `arch_widget_path`, `atomic_provider_access`,
  `atomic_page_consumer_widget`, `typed_id_raw_id`, `records_map_return`, `avoid_object_map_cast`,
  `vo_public_raw_constructor`, `domain_entity_primitive_factory`,
  `domain_raw_required_string`, `domain_unit_primitive`,
  `domain_custom_copy_with`, `freezed_disable_map_when_required`,
  `use_hive_ce_flutter_import`, `hive_field_no_vo_type`.
- Navigation: `guard_context_pop`, `pop_fallback_helper_must_check_navigator_stack`,
  `avoid_route_param_throw_in_build`, `router_string_nav`, `router_gorouter_of`,
  `router_untyped_navigator_push`, `router_direct_route_call`,
  `router_raw_route_definition`,
  `router_modal_local_helpers`,
  `router_container_navigation_escape`,
  `router_context_navigation_extension`,
  `router_navigation_wrapper_api`, `router_pop_then_push`,
  `router_redirect_watch`, `router_redirect_loading_bounce`,
  `router_splash_waits_for_initial_sync`,
  `router_complex_extra`.
- Reusable presentation widgets: `presentation_widget_navigation_forbidden`,
  `presentation_widget_controller_state`,
  `presentation_widget_infrastructure_dependency`.
- UI/performance/date: `avoid_widget_build_helpers`, `avoid_shrink_wrap`,
  `style_raw_token`, `style_raw_text_style`,
  `l10n_context_direct_access`, `l10n_string_concatenation`,
  `l10n_notifier_localized_copy`, `widget_preview_import_leak`,
  `widget_preview_platform_dependency`, `widget_preview_screen`,
  `ui_snackbar_boundary`, `ui_base_control_outside_library`,
  `widget_material_boundary` (raw `Material` / `Ink` / `InkWell` outside owners),
  `a11y_text_scale_clamp`, `datetime_now_requires_timezone_intent`,
  `ad_hoc_intl_format`, `inline_num_clamp`, `record_use_outside_ffi`,
  `avoid_private_widget_classes`, `perf_build_work`, `perf_listview_children`,
  `state_empty_string_sentinel`, `state_bool_string_sentinel`,
  `state_raw_response`, `state_raw_error_to_string`,
  `state_broad_invalidation`.
- Tests/config: `flutter_skill_project_config`, `test_provider_container`,
  `test_uncontrolled_scope`, `test_create_container`, `test_mock_concrete`,
  `test_pump_and_settle`, `test_tap_at`, `test_inline_value_key`,
  `test_first_match_finder`, `test_notifier_override`,
  `test_text_label_selector`, `test_e2e_blind_sleep`.
- Effective Dart/config shape: canonical configs require
   `always_declare_return_types`, `type_annotate_public_apis`,
   `avoid_positional_boolean_parameters`,
   `avoid_equals_and_hash_code_on_mutable_classes`, `avoid_returning_this`,
   `avoid_setters_without_getters`, `prefer_mixin`, and
  `use_to_and_as_if_applicable`. `prefer_type_over_var` (default-enabled, error)
  requires an explicit type instead of `var`; inferred `final` stays allowed.
- Effective Dart Design API safety not covered by upstream lints:
  `avoid_futureor_return_type`,
  `avoid_nullable_async_or_collection_return_type`, and
  `avoid_public_late_final_without_initializer`.

Additional-lint coverage that also maps to the skill refs:

- `use_dedicated_media_query_methods` covers `MediaQuery.of(context).size`
  style usage and suggests `MediaQuery.sizeOf(context)` or other dedicated
  methods.
- `use_context_is_current_modal_route` covers route-current guards and keeps
  raw `ModalRoute` current-route checks inside the context extension owner.
- `avoid_incorrect_image_opacity`, `avoid_shrink_wrap_in_lists`,
  `use_sliver_prefix`, `always_remove_listener`, `dispose_fields`,
  `dispose_provided_instances`, `avoid_ref_read_inside_build`,
  and `avoid_mounted_in_setstate` overlap with performance, lifecycle, and
  Riverpod/widget safety references.

## Skill Reference Coverage Matrix

Every `building-flutter-apps` reference was reviewed for analyzer-suitable
rules. The table records the rule groups or runtime boundary that justify the
hover description and correction text.

| Skill reference | Analyzer-backed coverage or recorded boundary |
| --- | --- |
| `analysis-options.md` | `cfg_analysis_options_canonical`, `cfg_strict_analysis`, `cfg_required_lints`, `cfg_generated_exclude`, `cfg_prohibited_lint_plugins`, `avoid_flutter_skill_lint_suppression` |
| `analysis_options.yaml` | Canonical include/plugins/analyzer/linter block; duplicate checks leave `flutter_lints` and `riverpod_lint` owned rules to those packages |
| `architecture.md` | `arch_domain_import`, `arch_storage_sdk_import`, `arch_domain_serialization`, `arch_interface_contract`, `arch_repository_generated_extends`, `arch_concrete_dependency`, `arch_widget_path`, `arch_model_missing_to_entity`, `arch_repository_inline_entity_mapping`, `arch_model_extends_entity`, `atomic_provider_access`, `avoid_object_map_cast`, `avoid_inline_error_codes`, `avoid_local_contract_key_constants`, runtime boundary for dual persistence owners |
| `atomic-design.md` | `style_raw_token`, `style_raw_text_style`, `atomic_provider_access`, `atomic_page_consumer_widget`, `arch_widget_path`, `widget_material_boundary`, runtime boundary for cross-feature widget promotion |
| `common-patterns.md` | `router_string_nav`, `router_gorouter_of`, `router_untyped_navigator_push`, `router_direct_route_call`, `router_raw_route_definition`, `router_modal_local_helpers`, `router_container_navigation_escape`, `router_context_navigation_extension`, `router_navigation_wrapper_api`, `router_pop_then_push`, `pop_fallback_helper_must_check_navigator_stack` (mounted + root/local Navigator fallback), `router_redirect_watch`, `router_redirect_loading_bounce`, `router_splash_waits_for_initial_sync`, `router_complex_extra`, `router_impure_redirect`, `router_shell_tab_push`, `guard_context_pop`, `use_context_is_current_modal_route`, `avoid_route_param_throw_in_build`, `state_broad_invalidation`, `widget_local_mutation_flag`, `storage_clear_preserves_migration_state`, runtime boundary for UX-specific debounce duration, `tab_host_swaps_child`, `indexed_stack_no_ticker_mode`, `tab_family_not_cached` |
| `dart-mcp-e2e-testing.md` | `cfg_e2e_entrypoint`, `avoid_flutter_host_driver_imports`, `test_inline_value_key`, `test_tap_at`, `test_first_match_finder`, `riverpod_notifier_override_with_value`, `test_e2e_blind_sleep`, runtime boundary for real device, logs, source-of-truth, cleanup, and multi-actor proof |
| `dart-patterns-records.md` | `record_use_outside_ffi`, `records_map_return`, `typed_id_raw_id`, `avoid_null_bang`, `prefer_wildcard_pattern`, `prefer_class_destructuring`, `use_existing_destructuring` |
| `error-reporting.md` | `crash_direct_firebase_call`, `crash_direct_sentry_call`, `crash_init_before_run_app`, `crash_custom_global_error_handler`, `avoid_run_zoned_guarded`, `crash_facade_public_api`, `crash_error_recursion`, `crash_sentry_send_default_pii`, `crash_sentry_capture_opt_in`, `crash_sentry_auth_token_in_source`, `crash_possible_pii` (keyword heuristic), `data_log_rethrow`, `destructive_failure_logged_before_reconcile` (name heuristic), runtime boundary for CI symbol upload, replay, performance/profile sampling, request bodies/headers, and user identity |
| `extensions-utilities.md` | `ui_snackbar_boundary`, `datetime_now_requires_timezone_intent`, `ad_hoc_intl_format`, `inline_num_clamp`, `avoid_magic_literals`, `use_context_is_current_modal_route`, `dart_static_namespace`, `service_static_side_effect`, `fire_and_forget_missing_catch`, `use_unawaited_for_fire_and_forget_futures` |
| `flutter-optimizations.md` | `avoid_shrink_wrap`, `perf_listview_children`, `perf_build_work`, `a11y_text_scale_clamp`, `flutter_key_created_in_build`, `flutter_unique_or_global_key`, `flutter_opacity_widget`, `flutter_save_layer_filter`, `flutter_clip_save_layer`, `flutter_intrinsic_layout`, `flutter_animated_builder_child`, `flutter_widget_operator_equals`, `avoid_list_in_single_child_scroll_view`, `avoid_clip_rrect_container`, `use_dedicated_media_query_methods`, `dispose_fields` |
| `freezed-sealed.md` | `use_sealed_freezed_classes`, `use_freezed_instead_of_immutable`, `freezed_one_class_per_file`, `freezed_missing_private_constructor`, `freezed_per_class_explicit_to_json`, `freezed_to_json_with_from_json`, `freezed_legacy_when_map`, `async_value_switch_over_when`, `arch_domain_json_annotation`, `cfg_explicit_to_json` |
| `hive-persistence.md` | `hive_reserved_type_ids_missing`, `hive_duplicate_type_id`, `hive_duplicate_field_id`, `hive_type_on_freezed_class`, `hive_adapter_spec_domain_type`, `notifier_hive_access`, `hive_test_close_missing`, `avoid_unvalidated_persisted_map_cast`, runtime boundary for historical TypeId permanence |
| `layout-diagnostics.md` | `avoid_shrink_wrap`, `avoid_shrink_wrap_in_lists`, `avoid_flexible_outside_flex`, `avoid_positioned_outside_stack`, `avoid_unbounded_list_in_column`, `avoid_unbounded_text_field_in_row`, `avoid_orientation_layout`, `use_dedicated_media_query_methods`, `prefer_spacing` limited to repeated uniform gaps, runtime boundary for device-type layout checks |
| `localization.md` | `avoid_hardcoded_strings`, `l10n_context_direct_access`, `l10n_string_concatenation`, `l10n_notifier_localized_copy` |
| `mixins.md` | `mixin_mixin_class`, `mixin_name_suffix`, `mixin_mutable_state` |
| `networking.md` | `network_http_call_in_widget_or_notifier`, `datasource_concrete_http_client`, `network_failure_null_fallback`, `network_secret_in_widget`, `network_raw_http_failure_in_widget_or_notifier`, `appwrite_blocking_function_execution_in_client` (name heuristic), `destructive_failure_logged_before_reconcile`, runtime boundary for base-URL constants in widgets, source-of-truth refresh after mutations, and retry safety |
| `performance.md` | `riverpod_watch_no_select`, `avoid_widget_build_helpers`, `avoid_shrink_wrap`, `avoid_private_widget_classes`, `perf_listview_children`, `perf_build_work`, `state_empty_string_sentinel`, `state_bool_string_sentinel`, `state_raw_response`, `state_raw_error_to_string`, `a11y_text_scale_clamp`, `user_visible_duration_too_long`, `notifier_timer_without_on_dispose`, `flutter_*` optimization rules |
| `presentation-widgets.md` | `presentation_widget_navigation_forbidden`, `presentation_widget_controller_state`, `presentation_widget_infrastructure_dependency` |
| `riverpod-codegen.md` | `avoid_legacy_riverpod_apis`, `riverpod_read_init_state`, `riverpod_service_locator`, `riverpod_manual_provider`, `riverpod_generated_provider_alias`, `riverpod_widget_ref_outside_widget`, `riverpod_consumer_state_derived_cache`, `riverpod_consumer_state_provider_subscription`, `riverpod_listen_manual_forbidden`, `riverpod_event_counter_signal_forbidden`, `service_provider_watch_dependency`, `riverpod_config_destructuring`, `riverpod_watch_no_select`, `riverpod_select_arrow_syntax`, `riverpod_mutation_experimental_warning`, `riverpod_mutation_top_level`, `riverpod_mutation_ref_read`, `riverpod_auto_dispose_keepalive_dependencies`, `riverpod_feature_notifier_keepalive`, `riverpod_keepalive_family`, `use_ref_invalidate`; Riverpod-owned dependency/scoping/provider-shape diagnostics stay with `riverpod_lint` |
	| `services-and-singletons.md` | `service_singleton`, `service_static_side_effect`, `service_random_per_call`, `hidden_dependency_fallback`, `hidden_dependency_default_param`, `service_inline_concrete_dependency`, `service_provider_watch_dependency`, `fire_and_forget_missing_catch`, `use_unawaited_for_fire_and_forget_futures`, `fire_forget_in_tests`, `appwrite_blocking_function_execution_in_client` |
| `state-management.md` | `use_ref_mounted_after_await`, `use_context_mounted_after_await`, `async_context_mounted_style`, `avoid_mounted_check_in_finally`, `avoid_sync_notifier_state_read`, `avoid_silent_repository_null_return`, `notifier_ensure_deps`, `notifier_watch_method`, `notifier_stored_ref_field`, `service_provider_watch_dependency`, `riverpod_event_counter_signal_forbidden`, `widget_awaits_notifier_result`, `widget_local_mutation_flag`, `state_empty_string_sentinel`, `state_bool_string_sentinel`, `state_broad_invalidation`, `state_freezed_nullable_error`, runtime boundary for source-of-truth freshness, `async_value_loader_before_value` |
| `testing.md` | `cfg_e2e_entrypoint`, `test_provider_container`, `test_uncontrolled_scope`, `test_create_container`, `test_mock_concrete`, `test_pump_and_settle`, `test_tap_at`, `test_inline_value_key`, `test_first_match_finder`, `test_notifier_override`, `test_text_label_selector`, runtime boundary for event-contract and cross-runtime drift proof |
| `widget-previews.md` | `widget_preview_import_leak`, `widget_preview_platform_dependency` (dart:io, platform channels, Hive, Firebase, Dio, http; arbitrary native plugins are a runtime boundary), `widget_preview_screen` |

## Per-Code Skill Mapping

These registered skill codes were missing from this document before the final
sweep. Each row cites the skill reference that backs the rule, or records that
the skill has no backing sentence. Codes below error severity are listed in
`_nonErrorSkillDiagnostics` in `test/plugin_registration_test.dart`.

| Code | Skill reference | Backing text |
| --- | --- | --- |
| `ad_hoc_id_index_lookup` | `extensions/collections-helpers.md` | Named in the collection-helpers lint list |
| `app_shell_bootstrap_side_effects` | `common-patterns.md` | Rule 13: MUST keep the app shell declarative |
| `atom_widget_layer_dependency` | `atomic-design.md` | Hierarchy: atoms are the lowest widget layer |
| `avoid_any_version` | `core-stack.md` | Package table pins caret versions; project-config drift check |
| `avoid_dynamic_except_json_maps` | `analysis-options.md` | Type-safety profile; no MUST/NEVER, stays INFO |
| `bare_state_mounted_forbidden` | `common-patterns.md`, `SKILL.md` | Rule 11: never swap to `mounted`; T0 checklist: no bare `mounted` |
| `build_calls_mutating_instance_method` | `performance.md`, `common-patterns/modals-navigation.md` | Named in both lint lists |
| `collection_getter_allocates_each_access` | `performance.md`, `common-patterns/debounce-gate-batch.md` | Rule 14: NEVER allocate collections in getters used from `build()` |
| `domain_empty_string_sentinel` | `value-objects.md` | Do not use `''` as a missing-value sentinel in domain code |
| `expando_derived_cache_forbidden` | `performance.md` | Rules 6 and 14: no top-level/global `Expando` side tables |
| `freezed_required_value_class` | `freezed-sealed.md`, `hive-persistence.md` | Critical rule R7: immutable state/entities use sealed Freezed |
| `full_collection_load_in_loop` | `common-patterns/debounce-gate-batch.md` | Expose a batch loader; no MUST/NEVER, stays WARNING |
| `implicit_null_fallback` | `value-objects.md` | Nullability section; the skill never mandates this check, stays WARNING |
| `linear_id_lookup_in_hot_path` | `performance.md`, `common-patterns/debounce-gate-batch.md` | Rule 15: NEVER repeat id lookups in hot paths |
| `modal_high_frequency_watch_not_leaf` | `performance.md`, `common-patterns/modals-navigation.md` | Rule 13: NEVER watch ticking fields in a broad modal parent |
| `nested_linear_lookup_by_id` | `performance.md`, `extensions/collections-helpers.md` | Rule 15: pre-index by id with `Map` |
| `notifier_async_init_stale_state_write` | `SKILL.md` | T1 checklist: long-running sync/auth/import guards stale writes |
| `nullable_collection_type` | `value-objects.md`, `SKILL.md` | No items: non-null collection default; critical rule R5 |
| `prefer_publish_to_none` | none | Project-config drift check; the skill has no `publish_to` sentence |
| `riverpod_select_identity_forbidden` | `performance.md` | Read-first 1: never use `.select((value) => value)` |
| `riverpod_widget_provider_arg_wrapper` | `performance.md` | Rule 9: no provider-family arg wrappers in widget state |
| `save_all_full_collection_after_subset_mutation` | `performance.md`, `common-patterns/debounce-gate-batch.md` | Rule 16: NEVER persist full collections after a subset change |
| `unguarded_fire_and_forget_platform_command` | `services-and-singletons.md` | Fire-and-forget rule 3: catch internally; no MUST/NEVER, stays WARNING |
| `widget_actions_namespace_boundary` | `common-patterns.md` | Rule 14: NEVER put controller logic in widgets |
| `widget_derived_collection_logic` | `performance.md`, `common-patterns.md` | Performance rule 8 and common-patterns rule 14 |
| `widget_infra_dependency_boundary` | `presentation-widgets.md`, `SKILL.md` | Critical rule R8: screens/routes/notifiers own infrastructure |
| `widget_top_level_function_boundary` | `performance.md`, `common-patterns.md` | Performance rule 7: NEVER declare top-level widget helpers |
| `widget_try_catch_boundary` | `common-patterns.md` | Rule 14: no widget `try/catch` |

## Added In This Pass

Dart-source drift parity:

- `arch_repository_generated_extends`
- `riverpod_auto_dispose_keepalive_dependencies`
- `riverpod_feature_notifier_keepalive`
- `riverpod_select_arrow_syntax`
- `riverpod_mutation_experimental_warning`
- `riverpod_mutation_top_level`
- `riverpod_mutation_ref_read`
- `async_value_switch_over_when`
- `state_freezed_nullable_error`

Architecture/Freezed:

- `arch_model_missing_to_entity`
- `arch_model_extends_entity`
- `arch_domain_json_annotation`
- `freezed_missing_private_constructor`


- `pop_fallback_helper_must_check_navigator_stack`
- `router_impure_redirect`
- `router_shell_tab_push`

Flutter optimization:

- `flutter_key_created_in_build`
- `flutter_unique_or_global_key`
- `flutter_opacity_widget`
- `flutter_save_layer_filter`
- `flutter_clip_save_layer`
- `flutter_intrinsic_layout`
- `flutter_animated_builder_child`
- `flutter_widget_operator_equals`

Hive/Crash/services:

- `appwrite_blocking_function_execution_in_client`
- `destructive_failure_logged_before_reconcile`
- `storage_clear_preserves_migration_state`
- `hive_reserved_type_ids_missing`
- `hive_duplicate_type_id`
- `hive_duplicate_field_id`
- `hive_type_on_freezed_class`
- `hive_adapter_spec_domain_type`
- `notifier_hive_access`
- `hive_test_close_missing`
- `crash_direct_firebase_call`
- `crash_init_before_run_app`
- `fire_and_forget_missing_catch`
- `use_unawaited_for_fire_and_forget_futures`
- `service_static_side_effect`
- `service_random_per_call`
- `fire_forget_in_tests`

Registry/test helper improvements:

- `avoid_unnecessary_else_after_control_flow` enforces flat guard-style control
  flow after `return` / `throw` / `break` / `continue`, matching the skill's
  critical rule and Effective Dart's preference for clear control flow.
- `cfg_e2e_entrypoint` checks Flutter apps for `lib/main_dev.dart` with
  `enableFlutterDriverExtension()` before `runApp(...)`.
- `test_keys.dart` is treated as a central key registry filename.
- `test_first_match_finder` is narrower: `.first` only fires around finder
  usage instead of arbitrary collection access.

E2E and persistence boundaries:

- `avoid_flutter_host_driver_imports` rejects direct and transitive Flutter UI,
  target-only driver, and app-package imports from `test_driver/` host files.
- `avoid_unvalidated_persisted_map_cast` rejects direct typed-map casts in
  local persistence paths while allowing remote JSON decoding paths.

Modal snapshot / state teardown (0.7.0) — `dialog_source_rules`:

- `dialog_widget_subscribes_to_mutable_provider` — dialog/sheet widgets must
  not `ref.watch` the same provider their button calls
  `ref.read(...notifier).method()` on; pass an immutable snapshot through the
  constructor instead.
- `dialog_button_pop_then_state_mutation` — code after `Navigator.pop()` /
  `context.pop()` inside a dialog runs against a dying widget tree; move the
  side effect to the caller after `await showDialog<T>(...)`.
- `select_returns_unstable_record_identity` — record selects that read
  explicit getters returning a fresh `Map`/`Set`/`Iterable` per call (matched
  by getter name when unresolved) cause a rebuild on every notify; watch
  primitives or memoize. Stored fields keep their identity and are allowed.
- `build_method_assigns_to_field` — `build()` must be pure; no `this.x = ...`
  or `_field = ...` inside build.
- `widget_calls_notifier_teardown_after_await` — a widget that awaits a
  notifier mutation then calls `reset` / `clear` / `dispose` on the same
  notifier, or navigates with `.go(context)` / `context.go(...)`, may already
  be unmounted; let the notifier own success teardown and the screen
  self-navigate from observed state.
- `popscope_bypass_uses_go_not_pop` — pop navigation after an awaited modal
  triggers `PopScope.onPopInvoked`; use a typed `<Route>().go`.
- `modal_helper_requires_route_settings` — `showDialog` / `showModalBottomSheet`
  (and project `show*Dialog` / `show*Sheet` helpers) must pass `routeSettings`
  so the modal appears in observer/analytics logs.

Runtime-bug surface (0.7.0) — `runtime_bug_source_rules`:

- `sync_save_all_no_dirty_guard` — `.saveAll(... .map(Model.fromEntity)...)`
  in a sync push without a `changed.isEmpty` early-return rewrites the entire
  collection every cycle.
- `appwrite_blocking_function_execution_in_client` — Appwrite
  `createExecution(...)` calls inside destructive/sync/import/export/migration
  client methods must pass `xasync: true` and reconcile source-of-truth state
  instead of waiting synchronously for a potentially long-running Function. A
  destructive/batch remote call passed a resolved `waitForCompletion: true`
  reports the same way (networking.md "Long-Running Remote Work").
- `destructive_failure_logged_before_reconcile` — delete/remove/deactivate
  catch blocks should call a reconcile/verify/wait-for source-of-truth check
  before Crash/Sentry/Firebase error reporting. A catch around async-started
  long-running work (`startDeleteAccount(...)`, `xasync: true`) that reports and never
  reconciles reports the same way (networking.md "Long-Running Remote Work").
- `storage_clear_preserves_migration_state` — datasource/repository
  reset/clear methods must not read and restore migration/version/install markers
  before `.clear()` and restore them after, unless the wipe is intentionally
  destructive.
- `notifier_persistence_no_debounce` — a notifier with `_schedule*Persist` /
  `_persistDraft` helper reached from a synchronous or state-writing mutation
  path but no `Timer` / `Future.delayed` / `Debouncer` coalesces nothing;
  queue/generation tokens prevent stale writes only. Awaited one-shot
  lifecycle writes are allowed.
- `riverpod_listen_manual_forbidden` — `ref.listenManual(...)` is forbidden;
  use `ref.listen` in `build` for widget UI side effects, or move durable
  subscriptions to provider/notifier/service lifecycle.
- `riverpod_event_counter_signal_forbidden` — standalone `*Signal` / `*Event`
  / `*Pulse` / `*Serial` Riverpod providers (manual or `@riverpod` by generated
  provider name) are forbidden; fold the event
  serial/payload into the owning notifier state and listen to a concrete
  `.select((state) => state.successSerial)` field, or rename durable status
  state to a concrete `*StatusNotifier` / `*Lifecycle` provider.
- `webview_init_in_build_no_gate` — `InAppWebView` / `WebViewWidget` /
  `YoutubePlayer` / `VideoPlayer` constructed in `build()` without a
  `_user*` / `*Tapped` / `*Requested` boolean gate field pays the
  platform-channel cost on every mount.
- `service_storage_read_no_memo` — a `*Service` class whose method reads from
  `_storage.read` / `_box.get` with no `Map<String, ...>` memoization field
  re-hits storage every call.
- `service_provider_watch_dependency` — service/repository/datasource/client
  provider factories and Riverpod notifier members (including `build()`) must
  wire stable infrastructure deps with `ref.read`, not `ref.watch`; watching a
  resolved reactive state or config value (for example rebuilding a client from
  a live config provider) is allowed.
- `riverpod_config_destructuring` — a local read from `ref.watch`/`ref.read`
  of a provider whose resolved value is a `*Config` class, and used only
  through property reads, must be destructured
  (`final BackendConfig(:endpoint, :apiKey) = ref.watch(backendConfigProvider);`).
- `hidden_dependency_default_param` — constructor/function dependency seams such
  as `clock`, `delay`, `generator`, `authenticator`, or `createExecution` must
  be required and wired at the provider/composition root, not optional/defaulted.
- `keepalive_watches_unbounded_collection` — `@Riverpod(keepAlive: true)`
  whose `build()` returns or derives from `s.logs` / `s.items` /
  `s.entries` / `s.posts` etc. retains every entry for the session, including
  a pure projection that returns the source list reference (the skill's
  NEVER example); derive a bounded projection such as `s.count` instead. A
  provider whose watched source resolves (across files, via the generated
  `@ProviderFor`) to a `@Riverpod(keepAlive: true)` declaration is allowed,
  matching the performance guide's all-keepAlive lifecycle rule.
- `datasource_missing_batch_loader` — abstract `*LocalDatasource` /
  `*RemoteDatasource` with 5+ single-value async getters and no
  `loadAll` / `getAll` / `readAll` / `loadSettings` / `getSnapshot` forces
  N storage hits per screen.
- `notifier_zero_value_save_no_guard` — `ref.read(...notifier).save*(amount: ..,
  count: ..)` (and similar named args whose resolved type is `int`, `double` or
  `num`) without an enclosing `> 0` / `isNotEmpty` guard or an earlier
  `if (amount <= 0 && count <= 0) return;` persists empty rows the user did not
  intend. Value Object arguments such as `Distance` need no guard.
- `notifier_param_requires_value_object` — unit-bearing primitive locals
  (`*Meters` / `*Seconds` / `*Cents` / `*Bytes` / `*Pixels` etc.) passed into
  a notifier `save*` call should be wrapped at the widget→notifier boundary
  in a domain Value Object.
- `text_field_on_changed_no_debounce` — `TextField` /  `TextFormField` /
  `CupertinoTextField` / `SearchBar` `onChanged` (lambda or tear-off) that
  reaches async or remote work (an `await`, a Future/Stream-typed call, an
  async callee, or an unresolved call) without a `Timer` / `Debouncer` /
  `Future.delayed` in the file fires per keystroke. Project callees in other
  files are followed too, and a callee file that owns such a debounce counts
  as debounced. Synchronous state-only form updates (`copyWith` plus local
  validation) are allowed.
- `slider_on_changed_no_debounce` — `Slider` / `RangeSlider` / `CupertinoSlider`
  `onChanged` (lambda or tear-off) that reaches async or remote work fires
  continuously during drag; move to `onChangeEnd` or debounce.
- `scroll_listener_no_throttle` — `_scrollController.addListener(...)` doing
  notifier or async work without a `Timer` / `Debouncer` in the file fires
  on every scroll tick.

Source scanner change (0.7.0):

- `SourceScannerSource` now blanks `debugPrint(...)` / `print(...)` call
  bodies before any rule runs so identifiers buried inside log strings can
  never trigger a downstream rule. Char positions are preserved so diagnostic
  offsets stay aligned across blank zones.

## Deliberately Not Duplicated

These belong to `riverpod_lint`, the analyzer, or generated-code diagnostics,
so this plugin should not add duplicate reports:

- `prefer_contains` is already enabled by `package:flutter_lints/flutter.yaml`
  through `package:lints/recommended.yaml`.
- `avoid_public_notifier_properties` and `avoid_ref_inside_state_dispose` are
  owned by `riverpod_lint 3.1.9`. Verified against the
  [Riverpod lint changelog](https://pub.dev/packages/riverpod_lint/changelog).
- Missing `part` files or generated `.g.dart` wiring.
- Riverpod generated provider dependency metadata and scoped-provider override
  diagnostics already owned by Riverpod tooling.
- Basic Dart lints already required by the canonical analysis options, such as
  `prefer_const_constructors`, `unawaited_futures`, `discarded_futures`,
  `avoid_void_async`, `cancel_subscriptions`, and `close_sinks`. The package
  only adds companion guidance for the `VoidCallback` fire-and-forget case
  where `unawaited(...)` is the intended fix, while reusable helpers should
  return `Future<void>` and let callers choose `await` or `unawaited(...)`.

## Riverpod Package Compatibility

The lint package uses the shared analyzer-14.4 family in its `pubspec.yaml`:

- `analyzer 14.4.0`
- `analyzer_plugin 0.14.17`
- `analysis_server_plugin 0.3.23`
- `analyzer_testing 0.4.2`
- `riverpod_lint 3.1.9` in a Dart 3.13 consuming app's top-level `plugins:` block

The real analysis-server smoke test resolves both plugins together and checks
that diagnostics are emitted without `server.pluginError`. The analyzer-14.4
family is the shared package contract. The Flutter generator family remains
separate because its build process resolves analyzer 12.x for code generation.
Version truth lives in the Flutter skill's
`references/core-stack.md`.

## Runtime Proof Boundaries

These skill requirements are recorded as runtime or review proof obligations
instead of standalone analyzer diagnostics because a Dart file diagnostic cannot
prove the behavior by itself:

- Event-family mapping for realtime/sync/push/collaboration.
- Source-of-truth refresh proof after stale/generated/derived remote mutation.
- Writer/observer E2E proof, relaunch behavior, cleanup, and log inspection.
- Cross-runtime drift proof when the backend/runtime source is outside the
  analyzed Dart package.
- Hive TypeId/HiveField permanence across git history or released versions.
- Crashlytics symbol upload in CI.
- Accessibility outcomes such as contrast, 48x48 tap targets, and screen reader quality.

The former context-sensitive review bucket is now represented by either an
analyzer-backed diagnostic or this runtime-proof boundary:

- Prop drilling is covered by `riverpod_watch_no_select` and
  `atomic_provider_access`; legitimate data-only children remain a review proof.
- Dual persistence ownership is recorded as a review proof because it needs
  feature-level state ownership knowledge across files and storage backends.
- Source-of-truth refresh is recorded as runtime proof because only the backend
  read path can prove freshness.
- Debounce usage is covered by skill review and tests; the user-visible duration
  still depends on feature UX.
- `GlobalKey`/`UniqueKey`, `Opacity`, `Intrinsic*`, filter widgets, and
  widget equality have analyzer diagnostics in `flutter_optimization_source_rules`.
- Widget promotion to `core/widgets/` remains a review proof because it depends
  on cross-feature reuse intent, not only local syntax.
