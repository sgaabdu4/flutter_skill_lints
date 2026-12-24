import 'dart:math' as math;

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:flutter_skill_lints/src/rules/test_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/ui_single_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/ui_source_rules.dart';
import 'package:test/test.dart';

void main() {
  test('base controls and raw values outside the library and theme are reported', () async {
    await _run(_BaseControlsTest.new, (t) => t.reportsOutsideTheDefaultLibrary());
    await _run(_BaseControlsTest.new, (t) => t.allowsInsideTheDefaultLibrary());
    await _run(_BaseControlsTest.new, (t) => t.reportsControlsWithTypeArguments());
    await _run(_BaseControlsTest.new, (t) => t.reportsOnlyFlutterControls());
    await _run(_BaseControlsTest.new, (t) => t.reportsTheWholeButtonFamily());
    await _run(_BaseControlsTest.new, (t) => t.reportsMaterialButtonAndAutocomplete());
    await _run(_BaseControlsTest.new, (t) => t.reportsASubclassOfABaseControl());
    await _run(_BaseControlsTest.new, (t) => t.reportsSheetsDialogsAndTheirActions());
    await _run(_BaseControlsTest.new, (t) => t.reportsButtonsThatDrawTheirOwnIconButton());
    await _run(_BaseControlsTest.new, (t) => t.reportsAChipOnlyWithADeleteCallback());
    await _run(_BaseControlsTest.new, (t) => t.reportsAConstructorTearOff());
    await _run(_BaseControlsTest.new, (t) => t.reportsTogglesAndSliders());
    await _run(_BaseControlsTest.new, (t) => t.ignoresALibraryKeyInTheGatesFile());
    await _run(_BaseControlsTest.new, (t) => t.reportsAControlInferredFromAnotherFile());
    await _run(_BaseControlsTest.new, (t) => t.reportsAControlBuiltThroughAnAlias());
    await _run(_BaseControlsTest.new, (t) => t.ignoresAShorthandOnAnotherType());
    await _run(_BaseControlsTest.new, (t) => t.ignoresControlsInTestFixtureLibFolders());
    await _run(_BaseControlsTest.new, (t) => t.reportsControlsUnderLibTestFeatureFolder());
    await _run(_BaseControlsTest.new, (t) => t.reportsCupertinoContextMenu());
    for (final name in [
      'design_system',
      'acme_design_system',
      'acme_ui_kit',
      '"acme_ui_kit"',
      "'acme_ui_kit'",
      'acme_ui_kit # shared controls',
    ]) {
      await _run(_BaseControlsTest.new, (t) => t.allowsInsideThePackage(name));
    }
    for (final name in ['acme_app', 'design_system_demo', 'mydesign_system']) {
      await _run(_BaseControlsTest.new, (t) => t.reportsInsideThePackage(name));
    }
    await _run(_RawTokenTest.new, (t) => t.reportsRawValuesOutsideThemeFiles());
    await _run(_RawTokenTest.new, (t) => t.allowsRawValuesInThemeFiles());
    await _run(_ThemeNamedCheckoutRawTokenTest.new, (t) => t.reportsInThemeNamedCheckout());
    await _run(_NestedThemePackageRawTokenTest.new, (t) => t.allowsInNestedThemePackageRepo());
    await _run(_RawTextStyleTest.new, (t) => t.reportsAndAllowsDotShorthandTextStyle());
    await _run(_RawTextStyleTest.new, (t) => t.allowsNestedExampleTestHelper());
    await _run(_AppRootTextScaleTest.new, (t) => t.reportsInNestedExampleMain());
    await _run(_AppRootTextScaleTest.new, (t) => t.reportsInExampleTestFeatureApp());
    await _run(_AppRootTextScaleTest.new, (t) => t.ignoresTestFixtureMain());
    await _run(
      _SelfContainedTestFixtureScopeTest.new,
      (t) => t.allowsProviderScopeInSelfContainedFixtureMain(),
    );
  });
}

Future<void> _run<T extends _UiRuleTest>(T Function() create, Future<void> Function(T) body) async {
  final fixture = create()..setUp();
  try {
    await body(fixture);
  } finally {
    await fixture.tearDown();
  }
}

const _flutterLibrary = r'''
class Widget {
  const Widget();
}

class ElevatedButton extends Widget {
  const ElevatedButton();
}

class TextField extends Widget {
  const TextField();
}

class DropdownButton<T> extends Widget {
  const DropdownButton();
}

class DropdownButtonFormField<T> extends Widget {
  const DropdownButtonFormField();
}

class DropdownMenu<T> extends Widget {
  const DropdownMenu();
}

class AlertDialog extends Widget {
  const AlertDialog();
}

class SearchBar extends Widget {
  const SearchBar();
}

class FloatingActionButton extends Widget {
  const FloatingActionButton();
  const FloatingActionButton.extended();
}

class SegmentedButton<T> extends Widget {
  const SegmentedButton();
}

class ToggleButtons extends Widget {
  const ToggleButtons();
}

class MenuItemButton extends Widget {
  const MenuItemButton();
}

class SubmenuButton extends Widget {
  const SubmenuButton();
}

class PopupMenuButton<T> extends Widget {
  const PopupMenuButton();
}

class DropdownMenuFormField<T> extends Widget {
  const DropdownMenuFormField();
}

class MaterialButton extends Widget {
  const MaterialButton();
}

class RawMaterialButton extends Widget {
  const RawMaterialButton();
}

class RawAutocomplete<T> extends Widget {
  const RawAutocomplete();
}

class BackButton extends Widget {
  const BackButton();
}

class CloseButton extends Widget {
  const CloseButton();
}

class DrawerButton extends Widget {
  const DrawerButton();
}

class EndDrawerButton extends Widget {
  const EndDrawerButton();
}

class DatePickerDialog extends Widget {
  const DatePickerDialog();
}

class TimePickerDialog extends Widget {
  const TimePickerDialog();
}

class DateRangePickerDialog extends Widget {
  const DateRangePickerDialog();
}

class AboutDialog extends Widget {
  const AboutDialog();
}

class CupertinoActionSheet extends Widget {
  const CupertinoActionSheet();
}

class CupertinoActionSheetAction extends Widget {
  const CupertinoActionSheetAction();
}

class CupertinoContextMenu extends Widget {
  const CupertinoContextMenu();
}

class CupertinoDialogAction extends Widget {
  const CupertinoDialogAction();
}

class Chip extends Widget {
  const Chip({void Function()? onDeleted});
}

class ListTile extends Widget {
  const ListTile({void Function()? onTap});
}

class ExpandIcon extends Widget {
  const ExpandIcon({void Function(bool)? onPressed});
}

class TextSelectionToolbarTextButton extends Widget {
  const TextSelectionToolbarTextButton();
}

class Autocomplete<T> extends Widget {
  const Autocomplete();
}

class CupertinoSegmentedControl<T> extends Widget {
  const CupertinoSegmentedControl();
}

class CupertinoSlidingSegmentedControl<T> extends Widget {
  const CupertinoSlidingSegmentedControl();
}

class Checkbox extends Widget {
  const Checkbox();
}

class CheckboxListTile extends Widget {
  const CheckboxListTile();
}

class Radio<T> extends Widget {
  const Radio();
}

class RadioListTile<T> extends Widget {
  const RadioListTile();
}

class Switch extends Widget {
  const Switch();
  const Switch.adaptive();
}

class SwitchListTile extends Widget {
  const SwitchListTile();
}

class Slider extends Widget {
  const Slider();
}

class RangeSlider extends Widget {
  const RangeSlider();
}

class CupertinoCheckbox extends Widget {
  const CupertinoCheckbox();
}

class CupertinoRadio<T> extends Widget {
  const CupertinoRadio();
}

class CupertinoSwitch extends Widget {
  const CupertinoSwitch();
}

class CupertinoSlider extends Widget {
  const CupertinoSlider();
}

class Icon extends Widget {
  const Icon();
}

class TextStyle {
  const TextStyle({double? fontSize});
}

class EdgeInsets {
  const EdgeInsets.symmetric({double vertical = 0, double horizontal = 0});
}

class Pill extends Widget {
  const Pill({double? fontSize});
}
''';

const _import = "import 'package:flutter/material.dart';";

abstract class _UiRuleTest extends AnalysisRuleTest {
  String get ruleName;

  @override
  void setUp() {
    rule = uiSingleSourceRules
        .followedBy(uiSourceRules)
        .followedBy(testSourceRules)
        .singleWhere((rule) => rule.name == ruleName);
    newPackage('flutter').addFile('lib/material.dart', _flutterLibrary);
    super.setUp();
  }

  String get _gatesPath => '$testPackageRootPath/hard-eng.gates.json';

  void writeGates(String body) => newFile(_gatesPath, body);

  Future<void> assertReported(
    String path,
    List<String> lines, {
    List<String>? from,
    List<String>? imports,
  }) async {
    final head = imports == null ? _import : imports.join('\n');
    final source = '$head\n\n${lines.join('\n')}\n';
    newFile(path, source);
    await assertDiagnosticsInFile(path, [
      for (var i = 0; i < lines.length; i++) _lintAt(source, lines[i], from?[i] ?? ''),
    ]);
  }

  Future<void> assertClean(String path, List<String> lines, {bool withImport = true}) async {
    newFile(path, '${withImport ? '$_import\n\n' : ''}${lines.join('\n')}\n');
    await assertNoDiagnosticsInFile(path);
  }

  T _lintAt<T>(String source, String line, String from) {
    final start = source.indexOf(line);
    if (start < 0) throw StateError('Line not found: $line');
    final offset = start + line.indexOf(from);
    final lineEnd = source.indexOf('\n', offset);
    final end = lineEnd < 0 ? source.length : lineEnd;
    return lint(offset, math.max(1, end - offset), name: rule.name) as T;
  }
}

final class _BaseControlsTest extends _UiRuleTest {
  @override
  String get ruleName => 'ui_base_control_outside_library';

  static const _controls = [
    'Widget a = ElevatedButton();',
    'Widget b = TextField();',
    'Widget c = DropdownButton();',
    'Widget d = AlertDialog();',
    'Widget e = SearchBar();',
  ];

  Future<void> reportsOutsideTheDefaultLibrary() => assertReported(
    '$testPackageLibPath/features/home/home_screen.dart',
    _controls,
    from: ['ElevatedButton', 'TextField', 'DropdownButton', 'AlertDialog', 'SearchBar'],
  );

  Future<void> allowsInsideTheDefaultLibrary() =>
      assertClean('$testPackageLibPath/core/widgets/atoms/app_controls.dart', _controls);

  Future<void> allowsInsideThePackage(String name) async {
    newPubspecYamlFile(testPackageRootPath, 'name: $name\n');
    await assertClean('$testPackageLibPath/src/widgets/atoms/app_controls.dart', _controls);
  }

  Future<void> reportsInsideThePackage(String name) async {
    newPubspecYamlFile(testPackageRootPath, 'name: $name\n');
    await assertReported(
      '$testPackageLibPath/src/widgets/atoms/app_controls.dart',
      ['Widget a = TextField();'],
      from: ['TextField'],
    );
  }

  Future<void> reportsOnlyFlutterControls() async {
    await assertClean('$testPackageLibPath/features/own_search.dart', [
      'class Widget {',
      '  const Widget();',
      '}',
      'class SearchBar extends Widget {',
      '  const SearchBar();',
      '}',
      'Widget a = SearchBar();',
    ], withImport: false);
    await assertReported(
      '$testPackageLibPath/features/home/split.dart',
      ['Widget a = DropdownButton<\n  String\n>();'],
      from: ['DropdownButton'],
    );
    await assertReported(
      '$testPackageLibPath/features/home/shorthand.dart',
      ['TextField a = .new();'],
      from: ['.'],
    );
  }

  Future<void> reportsTheWholeButtonFamily() async {
    await assertReported(
      '$testPackageLibPath/features/home/family.dart',
      [
        'Widget a = FloatingActionButton();',
        'Widget b = FloatingActionButton.extended();',
        'Widget c = SegmentedButton<int>();',
        'Widget d = ToggleButtons();',
        'Widget e = MenuItemButton();',
        'Widget f = SubmenuButton();',
        'Widget g = PopupMenuButton<int>();',
        'Widget h = DropdownMenuFormField<int>();',
        'Widget i = CupertinoSlidingSegmentedControl<int>();',
        'Widget j = CupertinoSegmentedControl<int>();',
      ],
      from: [
        'FloatingActionButton',
        'FloatingActionButton.extended',
        'SegmentedButton',
        'ToggleButtons',
        'MenuItemButton',
        'SubmenuButton',
        'PopupMenuButton',
        'DropdownMenuFormField',
        'CupertinoSlidingSegmentedControl',
        'CupertinoSegmentedControl',
      ],
    );
    await assertClean('$testPackageLibPath/features/home/toggle.dart', ['Widget a = Icon();']);
  }

  Future<void> reportsMaterialButtonAndAutocomplete() => assertReported(
    '$testPackageLibPath/features/home/legacy.dart',
    [
      'Widget a = MaterialButton();',
      'Widget b = Autocomplete<int>();',
      'Widget c = RawMaterialButton();',
      'Widget d = RawAutocomplete<int>();',
      'Widget e = BackButton();',
      'Widget f = CloseButton();',
      'Widget g = DrawerButton();',
      'Widget h = EndDrawerButton();',
      'Widget i = DatePickerDialog();',
      'Widget j = TimePickerDialog();',
      'Widget k = DateRangePickerDialog();',
    ],
    from: [
      'MaterialButton',
      'Autocomplete',
      'RawMaterialButton',
      'RawAutocomplete',
      'BackButton',
      'CloseButton',
      'DrawerButton',
      'EndDrawerButton',
      'DatePickerDialog',
      'TimePickerDialog',
      'DateRangePickerDialog',
    ],
  );

  Future<void> reportsASubclassOfABaseControl() async {
    await assertReported(
      '$testPackageLibPath/features/home/subclass.dart',
      ['class SearchField extends TextField { const SearchField(); }'],
      from: ['TextField'],
    );
    await assertReported(
      '$testPackageLibPath/features/home/mixin_alias.dart',
      ['mixin Tracked {} class TrackedField = TextField with Tracked;'],
      from: ['TextField'],
    );
    await assertClean('$testPackageLibPath/features/home/subclass_clean.dart', [
      'class Badge extends Icon { const Badge(); }',
    ]);
  }

  Future<void> reportsSheetsDialogsAndTheirActions() => assertReported(
    '$testPackageLibPath/features/home/sheets.dart',
    [
      'Widget a = AboutDialog();',
      'Widget b = CupertinoActionSheet();',
      'Widget c = CupertinoActionSheetAction();',
      'Widget d = CupertinoDialogAction();',
    ],
    from: [
      'AboutDialog',
      'CupertinoActionSheet',
      'CupertinoActionSheetAction',
      'CupertinoDialogAction',
    ],
  );

  Future<void> ignoresALibraryKeyInTheGatesFile() async {
    writeGates('{"version": 1, "shipping": {"ui_library": ["lib/ui/*"]}}');
    await assertReported(
      '$testPackageLibPath/ui/app_controls.dart',
      ['Widget a = TextField();'],
      from: ['TextField'],
    );
    await assertClean('$testPackageLibPath/core/widgets/atoms/app_controls.dart', _controls);
  }

  Future<void> reportsButtonsThatDrawTheirOwnIconButton() => assertReported(
    '$testPackageLibPath/features/home/icon_buttons.dart',
    ['Widget a = ExpandIcon(onPressed: null);', 'Widget b = TextSelectionToolbarTextButton();'],
    from: ['ExpandIcon', 'TextSelectionToolbarTextButton'],
  );

  Future<void> reportsAChipOnlyWithADeleteCallback() async {
    await assertReported(
      '$testPackageLibPath/features/home/chips.dart',
      ['Widget a = Chip(onDeleted: () {});'],
      from: ['Chip'],
    );
    await assertReported(
      '$testPackageLibPath/features/home/chip_forms.dart',
      [
        'Widget Function({void Function()? onDeleted}) a = Chip.new;',
        'class Deletable extends Chip { const Deletable(); }',
      ],
      from: ['Chip', 'Chip'],
    );
    await assertClean('$testPackageLibPath/features/home/chips_clean.dart', [
      'Widget a = Chip();',
      'Widget c = Chip(onDeleted: null);',
      'Widget b = ListTile(onTap: () {});',
    ]);
  }

  Future<void> reportsAConstructorTearOff() async {
    writeFieldHelpers();
    await assertReported(
      '$testPackageLibPath/features/home/tearoff.dart',
      ['Widget Function() a = TextField.new;', 'Widget Function() b = AppField.new;'],
      imports: ["import '../fields.dart';", _import],
      from: ['TextField', 'AppField'],
    );
    await assertClean('$testPackageLibPath/features/home/tearoff_clean.dart', [
      'Widget Function() a = Icon.new;',
    ]);
  }

  Future<void> reportsTogglesAndSliders() => assertReported(
    '$testPackageLibPath/features/home/toggles.dart',
    [
      'Widget a = Checkbox();',
      'Widget b = CheckboxListTile();',
      'Widget c = Radio<int>();',
      'Widget d = RadioListTile<int>();',
      'Widget e = Switch.adaptive();',
      'Widget f = SwitchListTile();',
      'Widget g = Slider();',
      'Widget h = RangeSlider();',
      'Widget i = CupertinoCheckbox();',
      'Widget j = CupertinoRadio<int>();',
      'Widget k = CupertinoSwitch();',
      'Widget l = CupertinoSlider();',
    ],
    from: [
      'Checkbox',
      'CheckboxListTile',
      'Radio',
      'RadioListTile',
      'Switch',
      'SwitchListTile',
      'Slider',
      'RangeSlider',
      'CupertinoCheckbox',
      'CupertinoRadio',
      'CupertinoSwitch',
      'CupertinoSlider',
    ],
  );

  void writeFieldHelpers() => newFile('$testPackageLibPath/features/fields.dart', '''
$_import

typedef AppField = TextField;

Widget acceptField(TextField field) => field;
''');

  Future<void> reportsAControlInferredFromAnotherFile() async {
    writeFieldHelpers();
    await assertReported(
      '$testPackageLibPath/features/home/inferred.dart',
      ['Object a = acceptField(.new());'],
      imports: ["import '../fields.dart';"],
      from: ['.new'],
    );
  }

  Future<void> reportsAControlBuiltThroughAnAlias() async {
    writeFieldHelpers();
    await assertReported(
      '$testPackageLibPath/features/home/aliased.dart',
      ['Object a = AppField();'],
      imports: ["import '../fields.dart';"],
      from: ['AppField'],
    );
  }

  Future<void> ignoresAShorthandOnAnotherType() async {
    newFile('$testPackageLibPath/features/home/zero.dart', 'Duration a = .zero;\n');
    await assertNoDiagnosticsInFile('$testPackageLibPath/features/home/zero.dart');
  }

  Future<void> ignoresControlsInTestFixtureLibFolders() => assertClean(
    '$testPackageRootPath/test/fixtures/lib/controls.dart',
    ['Widget a = TextField();'],
  );

  Future<void> reportsControlsUnderLibTestFeatureFolder() => assertReported(
    '$testPackageLibPath/features/test/presentation/screens/assessment_screen.dart',
    ['Widget a = TextField();'],
    from: ['TextField'],
  );

  Future<void> reportsCupertinoContextMenu() => assertReported(
    '$testPackageLibPath/features/home/context_menu.dart',
    ['Widget a = CupertinoContextMenu();'],
    from: ['CupertinoContextMenu'],
  );

  Future<void> reportsControlsWithTypeArguments() => assertReported(
    '$testPackageLibPath/features/home/home_screen.dart',
    [
      'Widget a = DropdownButton<String>();',
      'Widget b = DropdownButtonFormField<int>();',
      'Widget c = DropdownMenu<Map<String, int>>();',
    ],
    from: ['DropdownButton', 'DropdownButtonFormField', 'DropdownMenu'],
  );
}

final class _RawTokenTest extends _UiRuleTest {
  @override
  String get ruleName => 'style_raw_token';

  static const _raw = ['EdgeInsets a = .symmetric(vertical: 2);', 'Widget b = Pill(fontSize: 13);'];

  Future<void> reportsRawValuesOutsideThemeFiles() async {
    await assertReported('$testPackageLibPath/features/home/home_screen.dart', _raw);
    await assertReported('$testPackageLibPath/features/home/theme_data.dart', _raw);
  }

  Future<void> allowsRawValuesInThemeFiles() async {
    await assertClean('$testPackageLibPath/palette/spacing.dart', _raw);
    await assertClean('$testPackageLibPath/core/theme/spacing.dart', _raw);
    await assertClean('$testPackageLibPath/features/home/app_tokens.dart', _raw);
  }
}

final class _ThemeNamedCheckoutRawTokenTest extends _UiRuleTest {
  @override
  String get ruleName => 'style_raw_token';

  @override
  String get testPackageRootPath => '/home/theme';

  Future<void> reportsInThemeNamedCheckout() =>
      assertReported('$testPackageRootPath/example/demo.dart', _RawTokenTest._raw);
}

final class _NestedThemePackageRawTokenTest extends _UiRuleTest {
  @override
  String get ruleName => 'style_raw_token';

  @override
  String get testPackageRootPath => '/home/repo/packages/theme';

  Future<void> allowsInNestedThemePackageRepo() async {
    newFolder('/home/repo/.git');
    await assertClean('$testPackageRootPath/example/demo.dart', _RawTokenTest._raw);
  }
}

final class _AppRootTextScaleTest extends _UiRuleTest {
  @override
  String get ruleName => 'a11y_text_scale_clamp';

  Future<void> reportsInNestedExampleMain() => assertReported(
    '$testPackageRootPath/example/lib/main.dart',
    ['final x = TextScaler.linear(1.0);'],
    imports: ['class TextScaler { const TextScaler.linear(double factor); }'],
    from: ['final'],
  );

  Future<void> reportsInExampleTestFeatureApp() => assertReported(
    '$testPackageRootPath/example/lib/features/test/app.dart',
    ['final x = TextScaler.linear(1.0);'],
    imports: ['class TextScaler { const TextScaler.linear(double factor); }'],
    from: ['final'],
  );

  Future<void> ignoresTestFixtureMain() =>
      assertClean('$testPackageRootPath/test/fixtures/sample/lib/main.dart', [
        'class TextScaler { const TextScaler.linear(double factor); }',
        'final x = TextScaler.linear(1.0);',
      ], withImport: false);
}

final class _SelfContainedTestFixtureScopeTest extends _UiRuleTest {
  @override
  String get ruleName => 'test_uncontrolled_scope';

  @override
  String get testPackageRootPath => '/home/repo/test/fixtures/sample';

  Future<void> allowsProviderScopeInSelfContainedFixtureMain() async {
    newFolder('/home/repo/.git');
    await assertClean('$testPackageLibPath/main.dart', [
      'class ProviderScope { const ProviderScope(); }',
      'void runApp(Object app) {}',
      'void main() { runApp(const ProviderScope()); }',
    ], withImport: false);
  }
}

final class _RawTextStyleTest extends _UiRuleTest {
  @override
  String get ruleName => 'style_raw_text_style';

  Future<void> reportsAndAllowsDotShorthandTextStyle() async {
    const lines = ['TextStyle a = .new(fontSize: 18);'];
    await assertReported('$testPackageLibPath/features/home/home_screen.dart', lines, from: ['.']);
    await assertClean('$testPackageLibPath/colors/text_styles.dart', lines);
  }

  Future<void> allowsNestedExampleTestHelper() => assertClean(
    '$testPackageRootPath/example/test/support/fixtures.dart',
    ['TextStyle a = .new(fontSize: 18);'],
  );
}
