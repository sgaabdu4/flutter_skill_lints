import 'package:flutter_skill_lints/src/rules/async_loader_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

import 'analysis_rule_suite.dart';
import 'support/line_rule_test.dart';

void main() {
  analysisRuleSuite<_LoaderBeforeValueTest>(
    'AsyncValueLoaderBeforeValueTest',
    _LoaderBeforeValueTest.new,
    {
      'reportsLoadingArmBeforeDataArm': (t) => t.reportsLoadingArmBeforeDataArm(),
      'reportsIsLoadingPatternAndGuard': (t) => t.reportsIsLoadingPatternAndGuard(),
      'reportsStatementSwitchAndWrappedLoader': (t) => t.reportsStatementSwitchAndWrappedLoader(),
      'allowsLoaderAfterValueArm': (t) => t.allowsLoaderAfterValueArm(),
      'allowsArmsThatKeepData': (t) => t.allowsArmsThatKeepData(),
      'allowsOtherTypesAndNonLoaders': (t) => t.allowsOtherTypesAndNonLoaders(),
      'reportsIsLoadingReturnWithoutValueTest': (t) => t.reportsIsLoadingReturnWithoutValueTest(),
      'allowsIsLoadingReturnAfterValueTest': (t) => t.allowsIsLoadingReturnAfterValueTest(),
      'leavesWhenCallsToTheSwitchRule': (t) => t.leavesWhenCallsToTheSwitchRule(),
    },
  );
}

const _header = r'''
import 'package:flutter/widgets.dart';
import 'package:riverpod/riverpod.dart';

class Loader extends Widget {
  const Loader();
}

class Items extends Widget {
  const Items(Object? value);
}
''';

final class _LoaderBeforeValueTest extends LineRuleTest {
  @override
  List<ScannerRule> get rules => asyncLoaderSourceRules;
  @override
  String get ruleName => 'async_value_loader_before_value';

  Future<void> reportsLoadingArmBeforeDataArm() => reports(
    '''
$_header
Widget view(AsyncValue<int> items) => switch (items) {
  AsyncLoading() => const Loader(),
  AsyncError(:final error) => Items(error),
  AsyncData(:final value) => Items(value),
};

Widget dataFirst(AsyncValue<int> items) => switch (items) {
  AsyncData(:final value) => Items(value),
  AsyncError(:final error) => Items(error),
  AsyncLoading() => const CircularProgressIndicator(),
};
''',
    ['AsyncLoading() => const Loader()', 'AsyncLoading() => const Circular'],
  );

  Future<void> reportsIsLoadingPatternAndGuard() => reports(
    '''
$_header
Widget pattern(AsyncValue<int> items) => switch (items) {
  AsyncValue(isLoading: true) => const Loader(),
  AsyncValue(:final value) => Items(value),
};

Widget guard(AsyncValue<int> items) => switch (items) {
  _ when items.isLoading => const Loader(),
  AsyncValue(:final value) => Items(value),
};

Widget either(AsyncValue<int> items) => switch (items) {
  AsyncLoading() || AsyncError() => const Loader(),
  _ => const Items(null),
};
''',
    ['AsyncValue(isLoading', '_ when', 'AsyncLoading() ||'],
  );

  Future<void> reportsStatementSwitchAndWrappedLoader() => reports(
    '''
$_header
Widget view(AsyncValue<int> items) {
  switch (items) {
    case AsyncLoading():
      return const Center(child: CircularProgressIndicator());
    default:
      return const Items(null);
  }
}
''',
    ['AsyncLoading():'],
  );

  Future<void> allowsLoaderAfterValueArm() => allows('''
$_header
Widget hasValueFirst(AsyncValue<int> items) => switch (items) {
  AsyncValue(hasValue: true, :final requireValue) => Items(requireValue),
  AsyncError(:final error) => Items(error),
  AsyncLoading() => const Loader(),
  _ => const Loader(),
};

Widget nullCheckFirst(AsyncValue<int> items) => switch (items) {
  AsyncValue(:final value?) => Items(value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};
''');

  Future<void> allowsArmsThatKeepData() => allows('''
$_header
Widget spinnerBesideData(AsyncValue<int> items) => switch (items) {
  AsyncLoading(:final value) => Column(
    children: [Items(value), const CircularProgressIndicator()],
  ),
  _ => const Items(null),
};

Widget freshOnly(AsyncValue<int> items) => switch (items) {
  AsyncLoading(hasValue: false) => const Loader(),
  _ => const Items(null),
};

Widget guarded(AsyncValue<int> items) => switch (items) {
  _ when items.isLoading && !items.hasValue => const Loader(),
  _ => const Items(null),
};
''');

  Future<void> allowsOtherTypesAndNonLoaders() => allows('''
$_header
String label(AsyncValue<int> items) => switch (items) {
  AsyncLoading() => 'loading',
  _ => 'done',
};

sealed class Phase {}
final class PhaseLoading extends Phase {}
final class PhaseDone extends Phase {}

Widget phase(Phase phase) => switch (phase) {
  PhaseLoading() => const Loader(),
  PhaseDone() => const Items(null),
};

Widget refreshButton(AsyncValue<int> items) => switch (items) {
  AsyncLoading() => const Text('Please wait'),
  _ => const Items(null),
};
''');

  Future<void> reportsIsLoadingReturnWithoutValueTest() => reports(
    '''
$_header
Widget view(AsyncValue<int> items) {
  if (items.isLoading) return const Loader();
  return Items(items.value);
}

Widget braced(AsyncValue<int> items, bool busy) {
  if (busy || items.isReloading) {
    return const Center(child: CircularProgressIndicator());
  }
  return Items(items.value);
}
''',
    ['if (items.isLoading)', 'if (busy'],
  );

  Future<void> allowsIsLoadingReturnAfterValueTest() => allows('''
$_header
Widget inCondition(AsyncValue<int> items) {
  if (items.isLoading && !items.hasValue) return const Loader();
  if (items.isLoading && items.value == null) return const Loader();
  return Items(items.value);
}

Widget earlierReturn(AsyncValue<int> items) {
  if (items.hasValue) return Items(items.value);
  if (items.isLoading) return const Loader();
  return const Items(null);
}

Widget earlierLocal(AsyncValue<int> items) {
  final value = items.value;
  if (value != null) return Items(value);
  if (items.isLoading) return const Loader();
  return const Items(null);
}

Widget earlierCase(AsyncValue<int> items) {
  if (items case AsyncValue(:final value?)) return Items(value);
  if (items.isLoading) return const Loader();
  return const Items(null);
}

Widget negated(AsyncValue<int> items) {
  if (!items.isLoading) return Items(items.value);
  return const Loader();
}

class Form {
  bool get isLoading => true;
}

Widget otherFlag(Form form) {
  if (form.isLoading) return const Loader();
  return const Items(null);
}

void save(AsyncValue<int> items) {
  if (items.isLoading) return;
}
''');

  Future<void> leavesWhenCallsToTheSwitchRule() => allows('''
$_header
extension on AsyncValue<int> {
  Widget when({required Widget Function() loading}) => loading();
}

Widget view(AsyncValue<int> items) => items.when(loading: () => const Loader());
''');
}
