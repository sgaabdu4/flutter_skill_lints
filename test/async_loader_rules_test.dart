import 'package:flutter_skill_lints/src/rules/async_loader_source_rules.dart';
import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';

import 'analysis_rule_suite.dart';
import 'support/line_rule.dart';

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
      'allowsValueTestsHeldInLocals': (t) => t.allowsValueTestsHeldInLocals(),
      'allowsValueTestsOnPatternVariables': (t) => t.allowsValueTestsOnPatternVariables(),
      'reportsPatternVariablesWithNoValueTest': (t) => t.reportsPatternVariablesWithNoValueTest(),
      'allowsOtherValueArms': (t) => t.allowsOtherValueArms(),
      'reportsGuardsAndArmsThatDoNotNeedAValue': (t) => t.reportsGuardsAndArmsThatDoNotNeedAValue(),
      'allowsFirstLoadOnlyCondition': (t) => t.allowsFirstLoadOnlyCondition(),
      'allowsElseOfValueCondition': (t) => t.allowsElseOfValueCondition(),
      'allowsBranchesInsideValueTest': (t) => t.allowsBranchesInsideValueTest(),
      'allowsSwitchInsideValueTest': (t) => t.allowsSwitchInsideValueTest(),
      'allowsArmsThatTakeEveryValue': (t) => t.allowsArmsThatTakeEveryValue(),
      'allowsDestructuredValueAndNegatedReload': (t) => t.allowsDestructuredValueAndNegatedReload(),
      'reportsLoaderBesideOtherConditions': (t) => t.reportsLoaderBesideOtherConditions(),
      'allowsTestFiles': (t) => t.allowsTestFiles(),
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

  Future<void> allowsValueTestsOnPatternVariables() => allows('''
$_header
Widget condition(AsyncValue<int> p, AsyncValue<int> q) {
  final (a, b) = (p, q);
  if (a.isLoading && !a.hasValue) return const Loader();
  if (b.value == null && b.isLoading) return const Loader();
  return Items(a.value);
}

Widget earlier(AsyncValue<int> p, AsyncValue<int> q) {
  final (a, _) = (p, q);
  if (a.hasValue) return Items(a.value);
  if (a.isLoading) return const Loader();
  return Items(null);
}

Widget caseClause(AsyncValue<int> p, AsyncValue<int> q) {
  final (a, _) = (p, q);
  if (a.value case final value?) return Items(value);
  if (a.isLoading) return const Loader();
  return Items(null);
}

Widget guard(AsyncValue<int> p, AsyncValue<int> q) {
  final (a, _) = (p, q);
  return switch (a) {
    _ when a.hasValue => Items(a.value),
    AsyncLoading() => const Loader(),
    _ => Items(null),
  };
}

Widget named(({AsyncValue<int> first}) record) {
  final (:first) = record;
  if (first.isLoading && !first.hasValue) return const Loader();
  return Items(first.value);
}

Widget bound(AsyncValue<int> p) {
  if (p case final a) {
    if (a.isLoading && !a.hasValue) return const Loader();
  }
  return Items(p.value);
}

Widget arm(AsyncValue<int> p) {
  switch (p) {
    case final a:
      if (a.isLoading && !a.hasValue) return const Loader();
      return Items(a.value);
  }
}
''');

  Future<void> reportsPatternVariablesWithNoValueTest() => reports(
    '''
$_header
Widget plain(AsyncValue<int> p, AsyncValue<int> q) {
  final (a, _) = (p, q);
  if (a.isLoading) return const Loader();
  return Items(a.value);
}

Widget other(AsyncValue<int> p, AsyncValue<int> q) {
  final (c, b) = (p, q);
  if (b.hasValue) return Items(b.value);
  if (c.isLoading) return const Loader();
  return Items(c.value);
}
''',
    ['if (a.isLoading)', 'if (c.isLoading)'],
  );

  Future<void> leavesWhenCallsToTheSwitchRule() => allows('''
$_header
extension on AsyncValue<int> {
  Widget when({required Widget Function() loading}) => loading();
}

Widget view(AsyncValue<int> items) => items.when(loading: () => const Loader());
''');

  Future<void> allowsValueTestsHeldInLocals() => allows('''
$_header
Widget local(AsyncValue<int> async) {
  final items = async.value;
  if (async.isLoading && items == null) return const Loader();
  return Items(items);
}

Widget fallback(AsyncValue<List<int>> async) {
  final items = async.value ?? const [];
  if (async.isLoading && items.isEmpty) return const Loader();
  return Items(items);
}

Widget flag(AsyncValue<int> async) {
  final has = async.hasValue;
  if (!has && async.isLoading) return const Loader();
  return Items(async.value);
}

Widget guard(AsyncValue<int> async) {
  final has = async.hasValue;
  return switch (async) {
    _ when !has && async.isLoading => const Loader(),
    _ => const Items(null),
  };
}
''');

  Future<void> allowsOtherValueArms() => allows('''
$_header
Widget typed(AsyncValue<List<String>> async) => switch (async) {
  AsyncValue(value: final List<String> v) => Items(v),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget notNull(AsyncValue<int> async) => switch (async) {
  AsyncValue(value: != null) => Items(async.value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget guarded(AsyncValue<int> async) => switch (async) {
  _ when async.hasValue => Items(async.value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget compared(AsyncValue<int> async) => switch (async) {
  _ when async.value != null => Items(async.value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};
''');

  Future<void> reportsGuardsAndArmsThatDoNotNeedAValue() => reports(
    '''
$_header
Widget nullable(AsyncValue<int> async) => switch (async) {
  AsyncValue(isLoading: false, value: final int? v) => Items(v),
  AsyncError(:final error) => Items(error),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget untyped(AsyncValue<int> async) => switch (async) {
  _ when !async.hasValue => const Items(null),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget reloadOnly(AsyncValue<int> async) {
  if (async.isLoading && !async.isReloading) return const Loader();
  return Items(async.value);
}
''',
    ['AsyncLoading() =>', 'AsyncLoading() =>', 'if (async.isLoading'],
  );

  Future<void> allowsFirstLoadOnlyCondition() => allows('''
$_header
Widget view(AsyncValue<int> async) {
  if (async.isLoading && !async.isReloading && !async.isRefreshing) return const Loader();
  return Items(async.value);
}
''');

  Future<void> allowsElseOfValueCondition() => allows('''
$_header
Widget hasValue(AsyncValue<int> async) {
  if (async.hasValue) {
    return Items(async.requireValue);
  } else if (async.isLoading) {
    return const Loader();
  }
  return const Items(null);
}

Widget local(AsyncValue<int> a) {
  final v = a.value;
  if (v != null) {
    return Items(v);
  } else if (a.isLoading) {
    return const Loader();
  }
  return const Items(null);
}

Widget ifCase(AsyncValue<int> async) {
  if (async case AsyncValue(:final value?)) {
    return Items(value);
  } else if (async.isLoading) {
    return const Loader();
  }
  return const Items(null);
}

Widget valueCase(AsyncValue<int> async) {
  if (async.value case final value?) {
    return Items(value);
  } else {
    if (async.isLoading) return const Loader();
  }
  return const Items(null);
}

Widget earlierValueCase(AsyncValue<int> async) {
  if (async.value case final value?) return Items(value);
  if (async.isLoading) return const Loader();
  return const Items(null);
}
''');

  Future<void> allowsBranchesInsideValueTest() => allows('''
$_header
Widget missing(AsyncValue<int> async) {
  final items = async.value;
  if (items == null) {
    if (async.isLoading) {
      return const Loader();
    }
    return const Items(null);
  }
  return Items(items);
}

Widget noValue(AsyncValue<int> async) {
  if (!async.hasValue) {
    if (async.isLoading) return const Loader();
  }
  return Items(async.value);
}

Widget earlierSwitch(AsyncValue<int> async) {
  switch (async) {
    case AsyncValue(:final value?):
      return Items(value);
    default:
  }
  if (async.isLoading) return const Loader();
  return const Items(null);
}

Widget closure(AsyncValue<int> async) {
  if (async.hasValue) return Items(async.value);
  Widget body() {
    if (async.isLoading) return const Loader();
    return const Items(null);
  }

  return body();
}
''');

  Future<void> allowsSwitchInsideValueTest() => allows('''
$_header
Widget inIf(AsyncValue<int> async) {
  if (!async.hasValue) {
    return switch (async) {
      AsyncLoading() => const Loader(),
      _ => const Items(null),
    };
  }
  return Items(async.value);
}

Widget afterReturn(AsyncValue<int> async) {
  if (async.hasValue) return Items(async.value);
  switch (async) {
    case AsyncLoading():
      return const Loader();
    default:
      return const Items(null);
  }
}

Widget conditional(AsyncValue<int> async) => async.hasValue
    ? Items(async.value)
    : switch (async) {
        AsyncLoading() => const Loader(),
        _ => const Items(null),
      };

Widget collection(AsyncValue<int> async) => Column(
  children: [
    if (async.hasValue)
      Items(async.value)
    else
      switch (async) {
        AsyncLoading() => const Loader(),
        _ => const Items(null),
      },
  ],
);

Widget nested(AsyncValue<int> async) => switch (async.value) {
  null => switch (async) {
    AsyncLoading() => const Loader(),
    _ => const Items(null),
  },
  final value => Items(value),
};
''');

  Future<void> allowsArmsThatTakeEveryValue() => allows('''
$_header
Widget destructured(AsyncValue<int> async) => switch (async) {
  AsyncValue(:final value) when value != null => Items(value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget flag(AsyncValue<int> async) => switch (async) {
  AsyncValue(:final hasValue, :final value) when hasValue => Items(value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget alias(AsyncValue<int> async) => switch (async) {
  final v when v.hasValue => Items(v.value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget listValue(AsyncValue<List<int>> async) => switch (async) {
  AsyncValue(value: [...final xs]) => Items(xs),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget either(AsyncValue<int> a) => switch (a) {
  _ when a.hasError || a.hasValue => Items(a.value),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};
''');

  Future<void> allowsDestructuredValueAndNegatedReload() => allows('''
$_header
Widget destructured(AsyncValue<int> async) {
  final AsyncValue(:value) = async;
  if (value == null && async.isLoading) return const Loader();
  return Items(value);
}

Widget negated(AsyncValue<int> async) {
  if (async.isLoading && !(async.isReloading || async.isRefreshing)) return const Loader();
  return Items(async.value);
}
''');

  Future<void> reportsLoaderBesideOtherConditions() => reports(
    '''
$_header
Widget otherBranch(AsyncValue<int> async) {
  if (async.hasError) {
    return Items(async.error);
  } else if (async.isLoading) {
    return const Loader();
  }
  return Items(async.value);
}

Widget otherTarget(AsyncValue<int> async, AsyncValue<int> other) {
  if (other.hasValue) {
    if (async.isLoading) return const Loader();
  }
  return Items(async.value);
}

Widget otherArm(AsyncValue<int> async) => switch (async) {
  AsyncValue(:final error) when error != null => Items(error),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};

Widget nullValue(AsyncValue<int> async) => switch (async) {
  AsyncValue(value: null) => const Items(null),
  AsyncLoading() => const Loader(),
  _ => const Items(null),
};
''',
    ['if (async.isLoading)', 'if (async.isLoading)', 'AsyncLoading() =>', 'AsyncLoading() =>'],
  );

  Future<void> allowsTestFiles() async {
    final file = newFile('$testPackageRootPath/test/a_test.dart', '''
$_header
Widget view(AsyncValue<int> async) {
  if (async.isLoading) return const Loader();
  return Items(async.value);
}
''');
    await assertNoDiagnosticsInFile(file.path);
  }
}
