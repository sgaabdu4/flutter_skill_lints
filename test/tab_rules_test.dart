import 'package:flutter_skill_lints/src/rules/source_scanner_rule.dart';
import 'package:flutter_skill_lints/src/rules/tab_source_rules.dart';

import 'analysis_rule_suite.dart';
import 'support/line_rule.dart';

void main() {
  analysisRuleSuite<_TabHostSwapsChildTest>('TabHostSwapsChildTest', _TabHostSwapsChildTest.new, {
    'reportsBodyIndexedFromList': (t) => t.reportsBodyIndexedFromList(),
    'reportsBodySwitchOnIndex': (t) => t.reportsBodySwitchOnIndex(),
    'reportsTabBarBodyByControllerIndex': (t) => t.reportsTabBarBodyByControllerIndex(),
    'reportsShellRouteWithBottomTabs': (t) => t.reportsShellRouteWithBottomTabs(),
    'allowsKeptAliveHosts': (t) => t.allowsKeptAliveHosts(),
    'allowsBodiesNotDrivenByTheTabIndex': (t) => t.allowsBodiesNotDrivenByTheTabIndex(),
    'allowsTestFiles': (t) => t.allowsTestFiles(),
  });
  analysisRuleSuite<_IndexedStackTest>('IndexedStackNoTickerModeTest', _IndexedStackTest.new, {
    'reportsUnwrappedChildren': (t) => t.reportsUnwrappedChildren(),
    'reportsWrongTickerModeAndListField': (t) => t.reportsWrongTickerModeAndListField(),
    'allowsWrappedChildren': (t) => t.allowsWrappedChildren(),
    'allowsOtherEnabledExpressions': (t) => t.allowsOtherEnabledExpressions(),
    'allowsWrapperOfTheSameFile': (t) => t.allowsWrapperOfTheSameFile(),
    'allowsVisibilityThatStopsTickers': (t) => t.allowsVisibilityThatStopsTickers(),
    'reportsVisibilityThatKeepsTickers': (t) => t.reportsVisibilityThatKeepsTickers(),
    'reportsWrapperThatKeepsTickersOn': (t) => t.reportsWrapperThatKeepsTickersOn(),
    'allowsPlainChildrenThatChange': (t) => t.allowsPlainChildrenThatChange(),
    'allowsTestFiles': (t) => t.allowsTestFiles(),
    'allowsInertAndUnreadableChildren': (t) => t.allowsInertAndUnreadableChildren(),
  });
  analysisRuleSuite<_TabFamilyTest>('TabFamilyNotCachedTest', _TabFamilyTest.new, {
    'reportsUncachedFamilyInTabBarView': (t) => t.reportsUncachedFamilyInTabBarView(),
    'reportsUncachedFamilyInSwappedBody': (t) => t.reportsUncachedFamilyInSwappedBody(),
    'reportsNotifierFamilyThatUsesAnotherExtension': (t) =>
        t.reportsNotifierFamilyThatUsesAnotherExtension(),
    'allowsCachedFamilies': (t) => t.allowsCachedFamilies(),
    'allowsReadsOutsideSwappedTabs': (t) => t.allowsReadsOutsideSwappedTabs(),
    'allowsTabsThatKeepThemselvesAlive': (t) => t.allowsTabsThatKeepThemselvesAlive(),
    'reportsTabThatDeclinesKeepAlive': (t) => t.reportsTabThatDeclinesKeepAlive(),
    'allowsTestFiles': (t) => t.allowsTestFiles(),
  });
}

const _widgetsImport = r'''
import 'package:flutter/material.dart';
''';

const _pages = r'''
class HomePage extends StatelessWidget {
  const HomePage();
  @override
  Widget build(BuildContext context) => const Text('home');
}

class SettingsPage extends StatelessWidget {
  const SettingsPage();
  @override
  Widget build(BuildContext context) => const Text('settings');
}
''';

final class _TabHostSwapsChildTest extends LineRuleTest {
  @override
  List<ScannerRule> get rules => tabSourceRules;
  @override
  String get ruleName => 'tab_host_swaps_child';

  Future<void> reportsBodyIndexedFromList() => reports(
    '''
$_widgetsImport
$_pages
const pages = [HomePage(), SettingsPage()];

Widget navigation(int index) => Scaffold(
  body: pages[index],
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);

Widget bottom(int index) => Scaffold(
  body: SafeArea(child: pages[index]),
  bottomNavigationBar: SafeArea(child: BottomNavigationBar(currentIndex: index)),
);
''',
    ['pages[index],', 'pages[index]),'],
  );

  Future<void> reportsBodySwitchOnIndex() => reports(
    '''
$_widgetsImport
$_pages
enum Tab { home, settings }

Widget number(int index) => Scaffold(
  body: switch (index) {
    0 => const HomePage(),
    _ => const SettingsPage(),
  },
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);

Widget named(Tab tab) => Scaffold(
  body: switch (tab) {
    Tab.home => const HomePage(),
    Tab.settings => const SettingsPage(),
  },
  bottomNavigationBar: NavigationBar(selectedIndex: tab.index),
);
''',
    ['switch (index)', 'switch (tab)'],
  );

  Future<void> reportsTabBarBodyByControllerIndex() => reports(
    '''
$_widgetsImport
$_pages
const pages = [HomePage(), SettingsPage()];

Widget view(TabController tabs) => Scaffold(
  appBar: AppBar(bottom: TabBar(controller: tabs)),
  body: pages[tabs.index],
);
''',
    ['pages[tabs.index]'],
  );

  Future<void> reportsShellRouteWithBottomTabs() => reports(
    '''
$_widgetsImport
import 'package:go_router/go_router.dart';

class Shell extends StatelessWidget {
  const Shell({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: child, bottomNavigationBar: const NavigationBar());
}

final direct = ShellRoute(
  builder: (context, state, child) =>
      Scaffold(body: child, bottomNavigationBar: const BottomNavigationBar()),
);

final wrapped = ShellRoute(builder: (context, state, child) => Shell(child: child));
''',
    ['ShellRoute(', 'ShellRoute(builder'],
  );

  Future<void> allowsKeptAliveHosts() => allows('''
$_widgetsImport
import 'package:go_router/go_router.dart';
$_pages
final stateful = StatefulShellRoute.indexedStack(
  builder: (context, state, child) =>
      Scaffold(body: child, bottomNavigationBar: const NavigationBar()),
);

final chrome = ShellRoute(
  builder: (context, state, child) => Scaffold(appBar: const AppBar(), body: child),
);

Widget tabs(TabController controller) => Scaffold(
  appBar: AppBar(bottom: TabBar(controller: controller)),
  body: TabBarView(controller: controller, children: const [HomePage(), SettingsPage()]),
);

Widget stack(int index) => Scaffold(
  body: IndexedStack(index: index, children: const [HomePage(), SettingsPage()]),
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);
''');

  Future<void> allowsTestFiles() async {
    final file = newFile('$testPackageRootPath/test/a_test.dart', '''
$_widgetsImport
$_pages
const pages = [HomePage(), SettingsPage()];

Widget host(int index) => Scaffold(
  body: pages[index],
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);
''');
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> allowsBodiesNotDrivenByTheTabIndex() => allows('''
$_widgetsImport
$_pages
const pages = [HomePage(), SettingsPage()];

Widget otherIndex(int index, int item) => Scaffold(
  body: pages[item],
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);

Widget noBar(int index) => Scaffold(body: pages[index]);

Widget byName(Map<String, Widget> views, String name, int index) => Scaffold(
  body: views[name],
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);
''');
}

final class _IndexedStackTest extends LineRuleTest {
  @override
  List<ScannerRule> get rules => tabSourceRules;
  @override
  String get ruleName => 'indexed_stack_no_ticker_mode';

  Future<void> reportsUnwrappedChildren() => reports(
    '''
$_widgetsImport
$_pages
Widget view(int index) => IndexedStack(
  index: index,
  children: const [
    HomePage(),
    Center(child: CircularProgressIndicator()),
  ],
);

Widget generated(int index, List<int> ids) => IndexedStack(
  index: index,
  children: [for (final id in ids) Offstage(offstage: id != index, child: const HomePage())],
);
''',
    ['HomePage(),\n', 'Center(child', 'Offstage('],
  );

  Future<void> reportsWrongTickerModeAndListField() => reports(
    '''
$_widgetsImport
$_pages
Widget wrong(int index) => IndexedStack(
  index: index,
  children: [
    TickerMode(enabled: true, child: const HomePage()),
    SafeArea(child: TickerMode(enabled: true, child: const SettingsPage())),
  ],
);

class Host {
  Host(this.index);
  final int index;
  final pages = const [HomePage()];
  Widget build() => IndexedStack(index: index, children: pages);
}
''',
    ['TickerMode(enabled: true', 'SafeArea(', 'HomePage()];'],
  );

  Future<void> allowsWrappedChildren() => allows('''
$_widgetsImport
$_pages
Widget literal(int index) => IndexedStack(
  index: index,
  children: [
    TickerMode(enabled: index == 0, child: const HomePage()),
    SafeArea(child: TickerMode(enabled: 1 == index, child: const SettingsPage())),
  ],
);

Widget generated(int index, List<Widget> pages) => IndexedStack(
  index: index,
  children: [
    for (var i = 0; i < pages.length; i++) TickerMode(enabled: i == index, child: pages[i]),
  ],
);
''');

  Future<void> allowsOtherEnabledExpressions() => allows('''
$_widgetsImport
$_pages
enum Tab { home, settings }

Widget byEnum(Tab tab) => IndexedStack(
  index: tab.index,
  children: [
    TickerMode(enabled: tab == Tab.home, child: const HomePage()),
    TickerMode(enabled: tab == Tab.settings, child: const SettingsPage()),
  ],
);

Widget hidden(int index, bool visible) => IndexedStack(
  index: index,
  children: [
    TickerMode(enabled: visible && index == 0, child: const HomePage()),
    TickerMode(enabled: false, child: const SettingsPage()),
  ],
);

Widget toggle(bool second) => IndexedStack(
  index: second ? 1 : 0,
  children: [
    TickerMode(enabled: !second, child: const HomePage()),
    TickerMode(enabled: second, child: const SettingsPage()),
  ],
);
''');

  Future<void> allowsWrapperOfTheSameFile() => allows('''
$_widgetsImport
$_pages
class Kept extends StatelessWidget {
  const Kept({required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  Widget build(BuildContext context) => TickerMode(enabled: active, child: child);
}

class Faded extends StatefulWidget {
  const Faded({required this.active, required this.child});
  final bool active;
  final Widget child;
}

class FadedState extends State<Faded> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(child: TickerMode(enabled: widget.active, child: widget.child));
  }
}

Widget view(int index) => IndexedStack(
  index: index,
  children: [
    Kept(active: index == 0, child: const HomePage()),
    Faded(active: index == 1, child: const SettingsPage()),
  ],
);
''');

  Future<void> allowsVisibilityThatStopsTickers() => allows('''
$_widgetsImport
$_pages
Widget view(int index, bool keep) => IndexedStack(
  index: index,
  children: [
    Visibility(visible: index == 0, maintainState: true, child: const HomePage()),
    Visibility(visible: index == 1, maintainState: keep, child: const SettingsPage()),
    SafeArea(child: Visibility(visible: index == 2, child: const HomePage())),
  ],
);
''');

  Future<void> reportsVisibilityThatKeepsTickers() => reports(
    '''
$_widgetsImport
$_pages
Widget view(int index) => IndexedStack(
  index: index,
  children: [
    Visibility(maintainState: true, child: const HomePage()),
    Visibility(visible: true, maintainState: true, child: const HomePage()),
    Visibility(visible: index == 2, maintainState: true, maintainAnimation: true, child: const HomePage()),
    Visibility.maintain(visible: index == 3, child: const HomePage()),
    Visibility(visible: index == 4, replacement: const SettingsPage(), child: const HomePage()),
  ],
);
''',
    [
      'Visibility(maintainState',
      'Visibility(visible: true',
      'Visibility(visible: index == 2',
      'Visibility.maintain',
      'Visibility(visible: index == 4',
    ],
  );

  Future<void> reportsWrapperThatKeepsTickersOn() => reports(
    '''
$_widgetsImport
$_pages
class Kept extends StatelessWidget {
  const Kept({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TickerMode(enabled: true, child: child);
}

Widget view(int index, Widget page) => IndexedStack(
  index: index,
  children: [
    Kept(child: const HomePage()),
    SizedBox(child: page),
  ],
);
''',
    ['Kept(child', 'SizedBox(child'],
  );

  Future<void> allowsPlainChildrenThatChange() => allows('''
$_widgetsImport
Widget view(int index, String label, double size) => IndexedStack(
  index: index,
  children: [Text('\$label'), Icon(size: size), SizedBox(height: size)],
);
''');

  Future<void> allowsTestFiles() async {
    final file = newFile('$testPackageRootPath/test/a_test.dart', '''
$_widgetsImport
$_pages
Widget view(int index) => IndexedStack(index: index, children: [HomePage()]);
''');
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> allowsInertAndUnreadableChildren() => allows('''
$_widgetsImport
Widget inert(int index) => IndexedStack(
  index: index,
  children: const [
    Text('one'),
    SizedBox(),
    Center(child: Padding(child: Text('two'))),
    Column(children: [Text('three')]),
  ],
);

Widget unreadable(int index, List<Widget> pages, Widget page) => IndexedStack(
  index: index,
  children: pages,
);

Widget passed(int index, Widget page) => IndexedStack(index: index, children: [page]);
''');
}

const _familyHeader = r'''
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

class Family {
  const Family();
  Object call(int id) => Object();
}
''';

const _uncached = r'''
@riverpod
int orders(Ref ref, int userId) => userId;

@ProviderFor(orders)
const ordersProvider = Family();

class OrdersTab extends ConsumerWidget {
  const OrdersTab();
  @override
  Widget build(BuildContext context, [WidgetRef? ref]) {
    ref!.watch(ordersProvider(1));
    return const Text('orders');
  }
}
''';

final class _TabFamilyTest extends LineRuleTest {
  @override
  List<ScannerRule> get rules => tabSourceRules;
  @override
  String get ruleName => 'tab_family_not_cached';

  Future<void> reportsUncachedFamilyInTabBarView() => reports(
    '''
$_familyHeader
$_uncached
Widget view() => const TabBarView(children: [OrdersTab()]);

Widget inline() => TabBarView(
  children: [Consumer(builder: (context, ref) => Text('\${ref.watch(ordersProvider(2))}'))],
);
''',
    ['ordersProvider(1)', 'ordersProvider(2)'],
  );

  Future<void> reportsUncachedFamilyInSwappedBody() => reports(
    '''
$_familyHeader
$_uncached
const pages = [OrdersTab()];

Widget host(int index) => Scaffold(
  body: pages[index],
  bottomNavigationBar: NavigationBar(selectedIndex: index),
);
''',
    ['ordersProvider(1)'],
  );

  Future<void> reportsNotifierFamilyThatUsesAnotherExtension() => reports(
    '''
$_familyHeader
extension Doubled on int {
  int twice() => this * 2;
}

@riverpod
class Totals {
  int build(int id) => id.twice();
}

@ProviderFor(Totals)
const totalsProvider = Family();

class TotalsTab extends ConsumerWidget {
  const TotalsTab();
  @override
  Widget build(BuildContext context, [WidgetRef? ref]) {
    ref!.watch(totalsProvider(1));
    return const Text('totals');
  }
}

Widget view() => const TabBarView(children: [TotalsTab()]);
''',
    ['totalsProvider(1)'],
  );

  Future<void> allowsCachedFamilies() => allows('''
$_familyHeader
@riverpod
int cached(Ref ref, int id) {
  ref.keepAlive();
  return id;
}

@ProviderFor(cached)
const cachedProvider = Family();

@Riverpod(keepAlive: true)
int kept(Ref ref, int id) => id;

@ProviderFor(kept)
const keptProvider = Family();

extension CacheFor on Ref {
  void cacheFor(Duration duration) => keepAlive();
}

@riverpod
int helped(Ref ref, int id) {
  ref.cacheFor(const Duration(minutes: 1));
  return id;
}

@ProviderFor(helped)
const helpedProvider = Family();

@riverpod
int single(Ref ref) => 0;

@ProviderFor(single)
const singleProvider = 0;

class CachedTab extends ConsumerWidget {
  const CachedTab();
  @override
  Widget build(BuildContext context, [WidgetRef? ref]) {
    ref!.watch(cachedProvider(1));
    ref.watch(keptProvider(1));
    ref.watch(helpedProvider(1));
    ref.watch(singleProvider);
    return const Text('cached');
  }
}

Widget view() => const TabBarView(children: [CachedTab()]);
''');

  String _keptTab(String wantKeepAlive) =>
      '''
$_familyHeader
$_uncached
class KeptTab extends StatefulWidget {
  const KeptTab();
}

class KeptTabState extends State<KeptTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => $wantKeepAlive;

  @override
  Widget build(BuildContext context) =>
      Consumer(builder: (context, ref) => Text('\${ref.watch(ordersProvider(2))}'));
}

Widget view() => const TabBarView(children: [KeptTab()]);
''';

  Future<void> allowsTabsThatKeepThemselvesAlive() => allows(_keptTab('true'));

  Future<void> reportsTabThatDeclinesKeepAlive() =>
      reports(_keptTab('false'), ['ordersProvider(2)']);

  Future<void> allowsTestFiles() async {
    final file = newFile('$testPackageRootPath/test/a_test.dart', '''
$_familyHeader
$_uncached
Widget view() => const TabBarView(children: [OrdersTab()]);
''');
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> allowsReadsOutsideSwappedTabs() => allows('''
$_familyHeader
$_uncached
Widget screen() => const Scaffold(body: OrdersTab());

Widget keptStack(int index) => IndexedStack(
  index: index,
  children: [TickerMode(enabled: index == 0, child: const OrdersTab())],
);
''');
}
