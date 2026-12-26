# flutter_skill_lints

[![pub package](https://img.shields.io/pub/v/flutter_skill_lints.svg)](https://pub.dev/packages/flutter_skill_lints)
[![license](https://img.shields.io/github/license/sgaabdu4/flutter_skill_lints.svg)](https://github.com/sgaabdu4/flutter_skill_lints/blob/main/LICENSE)

Analyzer plugin that turns the
[`building-flutter-apps`](https://skills.sh/sgaabdu4/building-flutter-apps/building-flutter-apps)
skill's architecture and code-quality rules into Dart analyzer diagnostics,
plus a curated `many_lints`-inspired surface, so feedback shows up in your
IDE, `dart analyze`, and full-project Flutter analyzer runs.

Designed for Riverpod + codegen Flutter apps.

> **Highly opinionated by design:** This plugin enforces the accompanying
> `building-flutter-apps` skill's preferred architecture and code style. Treat
> it as a project policy package, not a neutral Dart/Flutter lint preset.
> Until v1.0.0, assume every release may include breaking changes as the lint
> surface is refined.

## Highlights

| Surface | Count |
| --- | ---: |
| Flutter skill warning rules | 242 |
| Flutter skill diagnostic codes | 251 |
| Additional Dart/Flutter warning rules | 239 |
| Additional Dart/Flutter diagnostic codes | 276 |
| Total unique diagnostic codes | 525 |
| Quick fixes | 63 |
| Assists | 1 |

## Quick Start

1. Add the plugin to the top-level `plugins` section of
   `analysis_options.yaml` (it is **not** a `pubspec.yaml` dependency):

   ```yaml
   include: package:flutter_lints/flutter.yaml

   plugins:
     riverpod_lint: ^3.1.9
     flutter_skill_lints: ^0.18.0

   analyzer:
     exclude:
       - ".dart_tool/**"
       - "**/*.g.dart"
       - "**/*.freezed.dart"
       - "**/*.gr.dart"
       - "**/*.arb"
     language:
       strict-inference: true
     errors:
       missing_required_param: error
       missing_return: error

   formatter:
     page_width: 100

   linter:
     rules:
       - always_use_package_imports
       - require_trailing_commas
       - prefer_single_quotes
       - directives_ordering
       - avoid_multiple_declarations_per_line
       - prefer_const_constructors
       - prefer_const_declarations
       - prefer_const_literals_to_create_immutables
       - prefer_final_locals
       # Effective Dart Design additions not covered by flutter_lints.
       - always_declare_return_types
       - type_annotate_public_apis
       - no_dynamic_casts
       - no_raw_types
       - avoid_positional_boolean_parameters
       - avoid_equals_and_hash_code_on_mutable_classes
       - avoid_returning_this
       - avoid_setters_without_getters
       - prefer_mixin
       - use_to_and_as_if_applicable
       - avoid_dynamic_calls
       - avoid_print
       - avoid_void_async
       - cancel_subscriptions
       - close_sinks
       - discarded_futures
       - unawaited_futures
   ```

2. Restart the Dart Analysis Server (most editors expose
   "Dart: Restart Analysis Server"; otherwise restart the IDE).

3. Run analysis:

   ```bash
   dart analyze       # CLI/CI gate; do not path-scope analysis
   dart test
   ```

   Full-project `flutter analyze` can be useful locally, but the
   `building-flutter-apps` skill uses `dart analyze` for CLI/CI because
   path-scoped Flutter analysis can drop plugin diagnostics.
   `flutter_skill_lints` can read project files and report configuration drift
   through Dart-analysis diagnostics, but it does not replace `flutter pub get`
   or pub.dev publish validation.

### Optional: install the companion skill

If you use Claude Code or another agent runtime that consumes
[skills.sh](https://skills.sh) skills, install the matching agent guidance:

```bash
pnpm dlx skills@latest add https://github.com/sgaabdu4/building-flutter-apps \
  --skill building-flutter-apps --agent claude-code codex
```

## Rules

Exact inventory lives in [doc/building-flutter-apps-lint-inventory.md](doc/building-flutter-apps-lint-inventory.md). Do not duplicate diagnostic-ID tables here.

| Surface | Source |
| --- | --- |
| Flutter skill diagnostics | `lib/src/rules/**` |
| Additional diagnostics | `lib/src/additional_lints/rules/**` |
| Counts + coverage summary | `doc/building-flutter-apps-lint-coverage.md` |
| Full IDs | `doc/building-flutter-apps-lint-inventory.md` |

## Examples

Each snippet shows the minimum context for the diagnostic to fire.

```dart
// lib/features/counter/presentation/counter_notifier.dart
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'counter_notifier.g.dart';

@riverpod
class CounterNotifier extends _$CounterNotifier {
  @override
  int build() => 0;

  Future<void> incrementLater() async {
    await Future<void>.delayed(Duration.zero);
    state = state + 1; // use_ref_mounted_after_await
  }
}
```

Also flagged: raw string or named route calls (`router_string_nav`), direct
`GoRouter.of(context)` usage (`router_gorouter_of`), injected router/context
route calls that bypass generated helpers (`router_direct_route_call`), raw
router or route definitions outside the router boundary or shared test router
helper (`router_raw_route_definition`), and direct page-route `Navigator` APIs
(`router_untyped_navigator_push`). Fix by
calling generated typed route helpers:

```dart
ProductDetailRoute(id: id).go(context);
await ProductCreateRoute(parentId: id).push<void>(context);
```

```dart
import 'dart:async';
import 'package:flutter/widgets.dart';

Future<void> saveLater<T>() async {}

void buildButton(VoidCallback onPressed) {}

void build() {
  buildButton(() {
    saveLater<void>(); // use_unawaited_for_fire_and_forget_futures
  });

  buildButton(() {
    unawaited(saveLater<void>());
  });
}

Future<void> precacheCachedNetworkImages(
  Iterable<ImageProvider<Object>> images,
  BuildContext context,
) async {
  await Future.wait([
    for (final image in images) precacheImage(image, context),
  ]);
}

void setupImages(
  Iterable<ImageProvider<Object>> images,
  BuildContext context,
) {
  unawaited(precacheCachedNetworkImages(images, context));
}
```

```dart
// lib/features/users/domain/user.dart
class User {
  const User({required this.userId, required this.orgId});

  final String userId; // typed_id_raw_id
  final String orgId;
}
```

`avoid_frame_deferral` refuses Flutter calls that defer work to the next
frame: `addPostFrameCallback`, `scheduleFrameCallback`, `scheduleFrame` and
`endOfFrame`. Fix the order of events at its cause instead. Drive the work from
state, a listener, a controller that corrects during layout, or the event
handler.

```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {}); // avoid_frame_deferral
}
```

`avoid_small_font_size` refuses a `fontSize` under 11 in a `TextStyle`
constructor, a dot shorthand constructor or a `copyWith` call. 11 is the iOS minimum in
Apple's Human Interface Guidelines and the Material 3 `labelSmall` size in
Flutter's `typography.dart`. Use 11 or more, or a style from the
text theme.

```dart
const TextStyle(fontSize: 10); // avoid_small_font_size
```

`avoid_detached_field_toggle` refuses a `TextField` or `TextFormField` with
`obscureText` whose show or hide control sits beside it, for example a
`TextButton` or `IconButton` in the same `Row`, or is a text label such as
"Show". Put an `IconButton` with a tooltip or semantic label in the
`suffixIcon` of the `InputDecoration` instead.

```dart
Row(
  children: [
    Expanded(child: TextField(obscureText: hidden)), // avoid_detached_field_toggle
    TextButton(onPressed: toggle, child: const Text('Show')),
  ],
);
```

`avoid_conflicting_filled_buttons` refuses two or more `FilledButton` or
`ElevatedButton` widgets (with their `.icon` and `.tonal` forms) in one `Row`
or `Wrap` when their fill colours differ. An explicit `backgroundColor` beside
a default fill counts as different. Two equal buttons, for an equal choice, are
not reported. Use one filled button for the main action and an outlined, text
or tonal button for the others.

```dart
Row(
  children: [
    FilledButton(
      onPressed: approve,
      style: FilledButton.styleFrom(backgroundColor: Colors.green),
      child: const Text('Approve'),
    ),
    FilledButton(
      onPressed: decline,
      style: FilledButton.styleFrom(backgroundColor: Colors.brown),
      child: const Text('Decline'),
    ),
  ],
); // avoid_conflicting_filled_buttons
```

## Standalone command

The rules also run without a plugin host or an analysis server, for use in a
build. Each GitHub release holds one program per platform as
`flutter_skill_lints-<platform>.tar.gz`, with a `SHA256SUMS` file. To build it
from a checkout:

```bash
dart pub get --enforce-lockfile
dart compile exe tool/flutter_skill_lints_command.dart -o flutter_skill_lints
```

This program also holds the rules of `riverpod_lint` 3.2.0, as
`riverpod_lint/missing_provider_scope` and so on. The package itself does not
depend on that plugin.

It takes no arguments. It reads one JSON object from stdin:

```json
{"roots": ["/work/app"], "sdk": "/opt/dart-sdk", "rules": ["avoid_null_bang"]}
```

- `roots`: absolute package roots. Run `dart pub get` first, also in each nested
  folder that has its own `pubspec.yaml` and Dart files, unless it is a
  workspace member.
- `sdk`: absolute Dart SDK folder.
- `rules`: rule names to run. Name at least one.
- `files` (optional): absolute paths of the Dart files to judge, each below one
  of the roots. The roots still give each rule its view of the project. Without
  it every file is judged.
- `store` (optional): an existing folder where the analyzer keeps its work for
  the next run. It grows with each version of a file, so delete it at times.

It writes one JSON object to stdout:

```json
{
  "format": 1,
  "version": "0.18.0",
  "analyzer": "14.8.0",
  "roots": ["/work/app"],
  "files": ["/work/app/lib/app.dart"],
  "findings": [
    {
      "file": "/work/app/lib/app.dart",
      "line": 2,
      "column": 39,
      "rule": "avoid_null_bang",
      "severity": "error",
      "message": "Avoid null assertion operators."
    }
  ],
  "ignored": []
}
```

- `findings` holds every finding. Ignore comments and `analysis_options.yaml`
  files do not remove any.
- `ignored` repeats the findings that an `// ignore:` or `// ignore_for_file:`
  comment would hide, with or without the name of the plugin in front.
- `rule` is the diagnostic code, as `dart analyze` prints it. A few rules report
  codes that differ from the rule name, such as `flutter_skill_project_config`.
- Only these rules report. Run `dart analyze` for the other diagnostics.
- Files are those `dart analyze` would read with no `exclude` entry. Folders
  whose name starts with `.` are skipped; `build` and generated files are read.

Exit code 0 means the run is complete, with or without findings. Exit code 2
means that nothing was judged: stdout is empty and stderr holds one line. This
covers bad input, an empty or missing rule list, an unknown rule, a root with no
`.dart_tool/package_config.json` in it or above it, a package config that names a
package folder that does not exist, a nested package that was never resolved, a
missing or newer Dart SDK, and a rule that fails.

It also covers a judged file that imports or exports something that is not
there: a `package:` URI that the config does not list or that has no file, a
missing `part`, or a missing `.g.dart`, `.freezed.dart` or `.gr.dart` file. Run
`dart pub get` and the code generator first. In a conditional import, only the
URI that the analysis reads needs a file, but each package must be listed. A
folder of templates that cannot resolve makes its root refuse: name narrower
roots, such as `/work/app/lib`.

## Configuration

Keep the enabled diagnostics active. Do not hide a finding with `ignore`,
`ignore_for_file`, an analyzer severity downgrade, a baseline, or a skipped
test. Fix the source, correct the package family, or update the canonical
rule when the contract is wrong. Generated files may be excluded only when
generation and compilation prove those files are valid.

## Troubleshooting

**Diagnostics don't appear.** Restart the Dart Analysis Server after editing
`analysis_options.yaml`. The plugin loads only at server start.

**Plugin fails to load.** Check that your project resolves the analyzer
versions listed under [Compatibility](#compatibility). Analyzer plugin APIs
are not stable across major versions.

**Conflict with `riverpod_lint`.** Both plugins are designed to coexist when
their top-level plugin constraints resolve with the analyzer 14.4 family.

## Compatibility

Targets the analyzer-14.4 shared plugin family and requires Dart 3.13 or
later. Verified against:

- `analysis_server_plugin 0.3.23`
- `analyzer 14.4.0`
- `analyzer_plugin 0.14.17`
- `analyzer_testing 0.4.2`
- `riverpod_lint 3.1.9` in a Dart 3.13 consumer

The real analysis-server smoke test resolves both plugins together, so the
shared analyzer-14.4 family is the package contract.

Recheck before publishing a new release.

## Development

```bash
dart format .
dart analyze
dart test
```

Run the full repository gate:

```bash
python3 .hooks/hard-eng.py check
```

Integration smoke test (creates a temporary Flutter app, outside the default `dart test` run):

```bash
dart test integration_test/plugin_smoke_test.dart --reporter expanded
```

## Release

A version bump merged to `main` triggers the release workflow, which tags
`vX.Y.Z`. The tag workflow publishes to pub.dev and creates the GitHub Release.

## Attribution

Inspired by [`many_lints`](https://pub.dev/packages/many_lints). Portions of
the internal analyzer rule implementation are distributed under the MIT
license. See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
