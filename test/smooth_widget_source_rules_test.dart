import 'package:flutter_skill_lints/src/rules/smooth_widget_source_rules.dart';

import 'support/motion_rule.dart';

void main() {
  motionRuleSuite(smoothWidgetSourceRules, {
    'image_network_no_decode_size': _decodeSize,
    'image_switch_no_gapless': _gapless,
    'no_transition_page_on_push': _noTransition,
    'hero_tag_not_unique': _hero,
    'fold_header_icon_only': _fold,
  });
}

const _decodeSize = [
  Row(
    'reports a network image with no decode size',
    'Widget a(String url) => Image.network(url);',
    reports: ['Image.network'],
  ),
  Row(
    'reports logical sizing with no size to apply it to',
    'Widget a(String url) => Image.network(url, useLogicalCacheSize: true);',
    reports: ['Image.network'],
  ),
  Row(
    'reports null sizes',
    'Widget a(String url) => Image.network(url, cacheWidth: null);',
    reports: ['Image.network'],
  ),
  Row('reports a dot shorthand', 'Image a(String url) => .network(url);', reports: ['.network']),
  Row('allows cacheWidth', 'Widget a(String url) => Image.network(url, cacheWidth: 200);'),
  Row(
    'allows cacheHeight with logical sizing',
    'Widget a(String url) => Image.network(url, cacheHeight: 80, useLogicalCacheSize: true);',
  ),
  Row(
    'allows a variable size',
    'Widget a(String url, int? w) => Image.network(url, cacheWidth: w);',
  ),
  Row('allows assets', "Widget a() => Image.asset('images/cat.png');"),
  Row('allows an svg url', "Widget a(String url) => Image.network('\$url/logo.svg');"),
  Row('allows an icon file url', "Widget a() => Image.network('https://a.dev/favicon.ico');"),
  Row(
    'allows another Image class',
    'class Photo { Photo.network(String url); }\nPhoto a(String url) => Photo.network(url);',
  ),
  Row('allows test files', 'Widget a(String url) => Image.network(url);', path: 'test/a_test.dart'),
];

const _state = '''
class A extends StatefulWidget {}
class S extends State<A> {
  var _index = 0;
  final urls = <String>[];
  String _title = '';
  void next() => setState(() => _index++);
  void rename() => setState(() => _title = 'x');
''';

const _gapless = [
  Row(
    'reports a url picked by state',
    '$_state  Widget build(BuildContext context) => Image.network(urls[_index]);\n}',
    reports: ['Image.network'],
  ),
  Row(
    'reports a provider built from state',
    "$_state  Widget build(BuildContext context) => Image(image: NetworkImage('a/\$_index'));\n}",
    reports: ['Image(image'],
  ),
  Row(
    'reports a hook value that the file writes',
    '''
class A extends StatelessWidget {
  Widget build(BuildContext context) {
    final page = useState(0);
    final next = () => page.value++;
    return Image.network('a/\${page.value}');
  }
}''',
    reports: ['Image.network'],
  ),
  Row(
    'allows gaplessPlayback',
    '$_state  Widget build(BuildContext context) => Image.network(urls[_index], gaplessPlayback: true);\n}',
  ),
  Row(
    'allows a chosen false',
    '$_state  Widget build(BuildContext context) => Image.network(urls[_index], gaplessPlayback: false);\n}',
  ),
  Row(
    'allows a source that state does not reach',
    '$_state  Widget build(BuildContext context) => Image.network(urls.first);\n}',
  ),
  Row(
    'allows assets picked by state',
    "$_state  Widget build(BuildContext context) => Image.asset('a/\$_index.png');\n}",
  ),
  Row(
    'allows an asset provider picked by state',
    "$_state  Widget build(BuildContext context) => Image(image: AssetImage('a/\$_index.png'));\n}",
  ),
  Row(
    'allows a keyed image that is replaced',
    '$_state  Widget build(BuildContext context) => Image.network(urls[_index], key: ValueKey(_index));\n}',
  ),
  Row('allows a parameter source', 'Widget a(String url) => Image.network(url);'),
];

const _push = '''
Page<void> flat(BuildContext c, Object s) => const NoTransitionPage(child: Text('a'));
''';

const _noTransition = [
  Row(
    'reports a sub route',
    '''
final r = GoRouter(routes: [
  GoRoute(path: '/', routes: [
    GoRoute(path: 'd', pageBuilder: (c, s) => const NoTransitionPage(child: Text('d'))),
  ]),
]);''',
    reports: ['NoTransitionPage'],
  ),
  Row(
    'reports a sub route below a branch root',
    '''
final r = StatefulShellRoute.indexedStack(branches: [
  StatefulShellBranch(routes: [
    GoRoute(path: '/', routes: [
      GoRoute(path: 'd', pageBuilder: (c, s) {
        return const NoTransitionPage(child: Text('d'));
      }),
    ]),
  ]),
]);''',
    reports: ['NoTransitionPage'],
  ),
  Row(
    'reports a typed sub route',
    '''
@TypedGoRoute<Home>(path: '/', routes: [TypedGoRoute<Detail>(path: 'd')])
class Home extends GoRouteData {}
class Detail extends GoRouteData {
  Page<void> buildPage(BuildContext c, Object s) => const NoTransitionPage(child: Text('d'));
}''',
    reports: ['NoTransitionPage'],
  ),
  Row(
    'reports a route that the file pushes',
    '''
class Detail extends GoRouteData {
  Page<void> buildPage(BuildContext c, Object s) => const NoTransitionPage(child: Text('d'));
}
extension Push on GoRouteData {
  void push(BuildContext context) {}
}
void open(BuildContext context) => Detail().push(context);''',
    reports: ['NoTransitionPage'],
  ),
  Row('allows shell branch roots', '''
final r = StatefulShellRoute.indexedStack(branches: [
  StatefulShellBranch(routes: [
    GoRoute(path: '/', pageBuilder: (c, s) => const NoTransitionPage(child: Text('h'))),
  ]),
]);'''),
  Row('allows shell route children inside a route', '''
final r = GoRoute(path: '/', routes: [
  ShellRoute(routes: [
    GoRoute(path: 'a', pageBuilder: (c, s) => const NoTransitionPage(child: Text('a'))),
  ]),
]);'''),
  Row('allows a top-level route', '''
final r = GoRouter(routes: [
  GoRoute(path: '/', pageBuilder: (c, s) => const NoTransitionPage(child: Text('a'))),
]);'''),
  Row('allows a redirect sub route', '''
final r = GoRoute(path: '/', routes: [
  GoRoute(
    path: 'old',
    redirect: (c, s) => '/',
    pageBuilder: (c, s) => const NoTransitionPage(child: Text('a')),
  ),
]);'''),
  Row('allows typed branch roots', '''
@TypedStatefulShellRoute<Shell>(branches: [
  TypedStatefulShellBranch(routes: [TypedGoRoute<Home>(path: '/')]),
])
class Shell {}
class Home extends GoRouteData {
  Page<void> buildPage(BuildContext c, Object s) => const NoTransitionPage(child: Text('h'));
}'''),
  Row('allows a route it cannot place', _push),
  Row('allows a page picked by a condition', '''
GoRoute a(bool wide) => GoRoute(path: '/', routes: [
  GoRoute(
    path: 'a',
    pageBuilder: (c, s) =>
        wide ? const NoTransitionPage(child: Text('a')) : const CustomTransitionPage(),
  ),
  GoRoute(path: 'b', pageBuilder: (c, s) {
    if (wide) return const NoTransitionPage(child: Text('b'));
    return const CustomTransitionPage();
  }),
  GoRoute(path: 'c', pageBuilder: (c, s) {
    if (!wide) return const CustomTransitionPage();
    return const NoTransitionPage(child: Text('c'));
  }),
  GoRoute(
    path: 'd',
    pageBuilder: (c, s) => switch (wide) {
      true => const NoTransitionPage(child: Text('d')),
      false => const CustomTransitionPage(),
    },
  ),
  GoRoute(path: 'e', pageBuilder: (c, s) {
    switch (wide) {
      case true:
        return const NoTransitionPage(child: Text('e'));
      case false:
        return const CustomTransitionPage();
    }
  }),
]);'''),
  Row(
    'reports a sub route listed under a condition',
    '''
GoRoute a(bool wide) => GoRoute(path: '/', routes: [
  if (wide) GoRoute(path: 'd', pageBuilder: (c, s) => const NoTransitionPage(child: Text('d'))),
]);''',
    reports: ['NoTransitionPage'],
  ),
];

const _hero = [
  Row(
    'reports the same literal twice in one list',
    '''
Widget a() => Column(children: [
  Hero(tag: 'avatar', child: Text('a')),
  Padding(child: Hero(tag: 'avatar', child: Text('b'))),
]);''',
    reports: ["Hero(tag: 'avatar', child: Text('b'))"],
  ),
  Row(
    'reports a constant tag in an item builder',
    '''
Widget a() => ListView.builder(
  itemBuilder: (context, index) => Hero(tag: 'avatar', child: Text('\$index')),
);''',
    reports: ["Hero(tag: 'avatar'"],
  ),
  Row(
    'reports a constant tag in a for element',
    '''
Widget a(List<int> items) => Column(children: [
  for (final item in items) Hero(tag: 'row', child: Text('\$item')),
]);''',
    reports: ["Hero(tag: 'row'"],
  ),
  Row('allows different tags', '''
Widget a() => Column(children: [
  Hero(tag: 'a', child: Text('a')),
  Hero(tag: 'b', child: Text('b')),
]);'''),
  Row('allows one tag on two screens of a file', '''
Widget list() => Center(child: Hero(tag: 'a', child: Text('a')));
Widget detail() => Center(child: Hero(tag: 'a', child: Text('a')));'''),
  Row('allows one tag on two branches', '''
Widget a(bool big) => Column(children: [
  if (big) Hero(tag: 'a', child: Text('a')) else Hero(tag: 'a', child: Text('b')),
  big ? Hero(tag: 'b', child: Text('a')) : Hero(tag: 'b', child: Text('b')),
]);'''),
  Row('allows one tag on stacked pages', '''
Widget a() => IndexedStack(children: [
  Hero(tag: 'a', child: Text('a')),
  Hero(tag: 'a', child: Text('b')),
]);'''),
  Row('allows an item id tag', '''
Widget a(List<int> ids) => ListView.builder(
  itemBuilder: (context, index) => Hero(tag: 'avatar-\${ids[index]}', child: Text('a')),
);
Widget b(List<int> ids) => Column(children: [
  for (final id in ids) Hero(tag: id, child: Text('a')),
]);'''),
  Row('allows one chosen item', '''
Widget a() => ListView.builder(
  itemBuilder: (context, index) => index == 0 ? Hero(tag: 'a', child: Text('a')) : Text('b'),
);
Widget b(List<int> ids) => Column(children: [
  for (final id in ids)
    if (id == 1) Hero(tag: 'b', child: Text('a')),
]);'''),
  Row(
    'allows a paged builder',
    "Widget a() => PageView.builder(itemBuilder: (c, i) => Hero(tag: 'a', child: Text('a')));",
  ),
];

String _foldState(String body) =>
    '''
class A extends StatefulWidget {}
class S extends State<A> {
  var _expanded = false;
  var _muted = false;
  void _toggle() => setState(() => _expanded = !_expanded);
  Widget build(BuildContext context) => $body;
}''';

const _button = 'IconButton(onPressed: _toggle, icon: Icon(Icons.expandMore))';

final _fold = [
  Row(
    'reports an icon that unfolds a titled row',
    _foldState("Row(children: [Expanded(child: Text('Title')), $_button])"),
    reports: ['IconButton'],
  ),
  Row(
    'reports an inline toggle in a wrapped button',
    _foldState('''Row(children: [
  Text('Title'),
  Padding(child: IconButton(
    onPressed: () => setState(() => _expanded = !_expanded),
    icon: Icon(Icons.expandMore),
  )),
])'''),
    reports: ['IconButton'],
  ),
  const Row(
    'reports a hook flag',
    '''
class A extends StatelessWidget {
  Widget build(BuildContext context) {
    final isFolded = useState(true);
    return Row(children: [
      Text('Title'),
      IconButton(onPressed: () => isFolded.value = !isFolded.value, icon: Text('v')),
    ]);
  }
}''',
    reports: ['IconButton'],
  ),
  Row(
    'allows an InkWell over the row',
    _foldState("InkWell(onTap: _toggle, child: Row(children: [Text('Title'), $_button]))"),
  ),
  Row(
    'allows an ExpansionTile',
    _foldState("ExpansionTile(title: Row(children: [Text('Title'), $_button]))"),
  ),
  Row(
    'allows a flag that does not fold',
    _foldState('''Row(children: [
  Text('Title'),
  IconButton(onPressed: () => setState(() => _muted = !_muted), icon: Icon(Icons.expandMore)),
])'''),
  ),
  Row(
    'allows a full screen tooltip',
    _foldState("""Row(children: [
  Text('Title'),
  IconButton(onPressed: _toggle, tooltip: 'Full screen', icon: Text('v')),
])"""),
  ),
  Row(
    'allows a full screen icon',
    _foldState(
      "Row(children: [Text('Title'), IconButton(onPressed: _toggle, icon: Icon(Icons.fullscreen))])",
    ),
  ),
  Row(
    'allows an open in full icon',
    _foldState(
      "Row(children: [Text('Title'), IconButton(onPressed: _toggle, icon: Icon(Icons.open_in_full))])",
    ),
  ),
  Row(
    'allows a zoom label around the button',
    _foldState("Row(children: [Text('Title'), Semantics(label: 'Zoom chart', child: $_button)])"),
  ),
  Row('allows a row with no title', _foldState('Row(children: [$_button])')),
  Row(
    'allows text that only labels another button',
    _foldState("Row(children: [TextButton(onPressed: () {}, child: Text('Save')), $_button])"),
  ),
  Row('allows an icon outside a row', _foldState("Column(children: [Text('Title'), $_button])")),
];
