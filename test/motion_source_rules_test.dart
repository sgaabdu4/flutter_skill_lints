import 'package:flutter_skill_lints/src/rules/motion_source_rules.dart';

import 'support/motion_rule.dart';

void main() {
  motionRuleSuite(motionSourceRules, {
    'android_zoom_transition': _zoom,
    'animated_switcher_child_no_key': _switcher,
    'motion_literal_not_token': _literal,
    'motion_no_reduce_check': _reduce,
  });
}

const _zoom = [
  Row(
    'reports zoom mapped to Android',
    '''
const t = PageTransitionsTheme(builders: {
  TargetPlatform.android: ZoomPageTransitionsBuilder(),
});''',
    reports: ['TargetPlatform.android'],
  ),
  Row(
    'reports shorthand keys and values',
    '''
const t = PageTransitionsTheme(builders: {
  .android: ZoomPageTransitionsBuilder(),
});''',
    reports: ['.android'],
  ),
  Row('allows predictive back on Android', '''
const t = PageTransitionsTheme(builders: {
  TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
});'''),
  Row('allows zoom on other platforms', '''
const t = PageTransitionsTheme(builders: {
  TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
  TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
});'''),
  Row(
    'reports a builders map with no Android entry',
    '''
const t = PageTransitionsTheme(builders: {
  TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
});''',
    reports: ['{'],
  ),
  Row('allows a builders map it cannot read', '''
const t = PageTransitionsTheme(builders: {});
PageTransitionsTheme a(Map<TargetPlatform, PageTransitionsBuilder> more, TargetPlatform p) =>
    PageTransitionsTheme(builders: {...more, TargetPlatform.iOS: ZoomPageTransitionsBuilder()});
PageTransitionsTheme b(TargetPlatform p) =>
    PageTransitionsTheme(builders: {p: PredictiveBackPageTransitionsBuilder()});
PageTransitionsTheme c() => PageTransitionsTheme(builders: {
  for (final p in TargetPlatform.values) p: PredictiveBackPageTransitionsBuilder(),
});
const d = <TargetPlatform, PageTransitionsBuilder>{
  TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
};'''),
];

String _switch(String child) =>
    '''
class A extends StatefulWidget {
  const A({required this.label});
  final String label;
}
class Badge extends StatelessWidget {
  const Badge(int n, {super.key});
}
class Keyed extends StatelessWidget {
  Keyed(int n) : super(key: ValueKey(n));
}
class S extends State<A> {
  var _on = false;
  var _count = 0;
  var _tint = 0;
  Widget? _slot;
  void tap() => setState(() => _count++);
  void flip() => setState(() => _on = !_on);
  void paint() => setState(() => _tint++);
  Widget build(BuildContext context) => AnimatedSwitcher(duration: Durations.short2, child: $child);
}''';

final _switcher = <Row>[
  Row('reports one widget whose text is state', _switch(r"Text('$_count')"), reports: ['Text(']),
  Row('reports one widget fed by the parent', _switch('Text(widget.label)'), reports: ['Text(']),
  Row(
    'reports branches of one type',
    _switch("_on ? Text('a') : Text('b')"),
    reports: ["Text('b')"],
  ),
  Row(
    'reports branches that share a key',
    _switch("_on ? Text('a', key: ValueKey(1)) : Text('b', key: ValueKey(1))"),
    reports: ["Text('b'"],
  ),
  Row(
    'reports branches of one project widget',
    _switch('_on ? Badge(1) : Badge(2)'),
    reports: ['Badge(2)'],
  ),
  Row(
    'reports switch branches of one type',
    _switch("switch (_count) { 0 => Text('a'), 1 => SizedBox(), _ => Text('b') }"),
    reports: ["Text('b')"],
  ),
  Row('allows a keyed child', _switch(r"Text('$_count', key: ValueKey(_count))")),
  Row('allows one keyed branch', _switch("_on ? Text('a', key: ValueKey(1)) : Text('b')")),
  Row('allows branches of different types', _switch("_on ? Text('a') : SizedBox()")),
  Row('allows a null branch', _switch("_on ? Text('a') : null")),
  Row('allows a child from elsewhere', _switch('_slot')),
  Row('allows a constant child', _switch("const Text('a')")),
  Row('allows a project widget that keys itself', _switch('_on ? Keyed(1) : Keyed(2)')),
  Row('allows an icon that only changes color', _switch('Icon(Icons.expandMore, color: _tint)')),
  Row(
    'allows a text that only changes style',
    _switch("Text('a', style: _on ? null : TextStyle())"),
  ),
  Row(
    'reports a text whose words and style change',
    _switch(r"Text('$_count', style: _on ? null : TextStyle())"),
    reports: ['Text('],
  ),
  Row(
    'allows an implicitly animated child',
    _switch('AnimatedOpacity(opacity: _count / 9, duration: Durations.short2)'),
  ),
  Row(
    'allows implicitly animated branches',
    _switch(
      '_on ? AnimatedContainer(duration: Durations.short2) '
      ': AnimatedContainer(duration: Durations.medium2)',
    ),
  ),
];

const _literal = [
  Row(
    'reports a literal duration and a Curves member',
    '''
Widget a() => AnimatedContainer(
  duration: const Duration(milliseconds: 300),
  curve: Curves.easeIn,
);''',
    reports: ['Duration(', 'Curves.'],
  ),
  Row(
    'reports one finding for one line',
    'Widget a() => AnimatedContainer(duration: Duration(seconds: 1), curve: Curves.easeIn);',
    reports: ['Duration('],
  ),
  Row(
    'reports a controller, a curve wrapper and a scroll call',
    '''
final c = AnimationController(duration: const Duration(milliseconds: 90));
final k = CurvedAnimation(parent: c, curve: Interval(0, 1, curve: Curves.linear));
void a(ScrollController s) => s.animateTo(0, duration: Durations.short2, curve: Curves.easeIn);''',
    reports: ['Duration(', 'Curves.linear', 'Curves.easeIn'],
  ),
  Row(
    'reports a transition page and a chosen literal',
    '''
Widget a(bool b) => AnimatedOpacity(
  opacity: 1,
  duration: b ? Duration.zero : const Duration(milliseconds: 80),
);
final p = CustomTransitionPage(transitionDuration: const Duration(milliseconds: 90));''',
    reports: ['Duration(milliseconds: 80', 'Duration(milliseconds: 90'],
  ),
  Row('allows tokens, zero and computed durations', '''
Widget a(int ms) => AnimatedContainer(duration: Durations.medium2, curve: Easing.standard);
Widget b(int ms) => AnimatedContainer(duration: Duration(milliseconds: ms));
Widget c() => AnimatedContainer(duration: Duration.zero);'''),
  Row(
    'allows springs',
    'void a(AnimationController c) => c.animateWith(SpringSimulation(1, 0, 1, 0));',
  ),
  Row('allows waits and other durations', '''
Future<void> a() => Future<void>.delayed(const Duration(milliseconds: 50));
class Cache { Cache({Duration? duration}); }
final c = Cache(duration: const Duration(days: 1));'''),
  Row('leaves a too long literal to user_visible_duration_too_long', '''
Widget a() => AnimatedContainer(
  duration: const Duration(milliseconds: 300),
);''', path: 'lib/features/a/presentation/widgets/a.dart'),
  Row(
    'reports a short literal in the same folder',
    'Widget a() => AnimatedContainer(duration: const Duration(milliseconds: 100));',
    path: 'lib/features/a/presentation/widgets/a.dart',
    reports: ['Duration('],
  ),
  Row(
    'allows theme files',
    'Widget a() => AnimatedContainer(duration: const Duration(milliseconds: 100));',
    path: 'lib/core/theme/motion.dart',
  ),
  Row(
    'allows tests',
    'Widget a() => AnimatedContainer(duration: const Duration(milliseconds: 100));',
    path: 'test/a_test.dart',
  ),
];

const _reduce = [
  Row(
    'reports the first moving transition of a file',
    '''
Widget a(Object o) => SlideTransition(position: o);
Widget b(Object o) => ScaleTransition(scale: o);''',
    reports: ['SlideTransition'],
  ),
  Row(
    'reports a slide transition page',
    '''
final p = CustomTransitionPage(
  transitionsBuilder: (c, a, b, child) => SlideTransition(position: a, child: child),
);''',
    reports: ['SlideTransition'],
  ),
  Row(
    'reports rotation',
    'Widget a(Object o) => RotationTransition(turns: o);',
    reports: ['RotationTransition'],
  ),
  Row('allows a reduceMotionOf read', '''
Widget a(BuildContext c, Object o) =>
    MediaQuery.reduceMotionOf(c) ? Text('a') : SlideTransition(position: o);'''),
  Row('allows a disableAnimations read', '''
Widget a(BuildContext c, Object o) =>
    MediaQuery.of(c).disableAnimations ? Text('a') : ScaleTransition(scale: o);'''),
  Row('allows a project helper', '''
extension Motion on BuildContext {
  bool get reduceMotion => true;
}
Widget a(BuildContext c, Object o) => c.reduceMotion ? Text('a') : ScaleTransition(scale: o);'''),
  Row('allows a prefersReducedMotion helper', '''
extension Motion on BuildContext {
  bool get prefersReducedMotion => true;
}
Widget a(BuildContext c, Object o) =>
    c.prefersReducedMotion ? Text('a') : ScaleTransition(scale: o);'''),
  Row('allows a transition that never moves', '''
Widget a(double turns) => RotationTransition(turns: AlwaysStoppedAnimation(turns));
Widget b() => SlideTransition(position: const AlwaysStoppedAnimation(1));'''),
  Row(
    'reports a moving transition after a stopped one',
    '''
Widget a() => ScaleTransition(scale: AlwaysStoppedAnimation(2.0));
Widget b(Object o) => SlideTransition(position: o);''',
    reports: ['SlideTransition'],
  ),
  Row('allows fades', 'Widget a(Animation<double> o) => FadeTransition(opacity: o);'),
  Row(
    'allows tests',
    'Widget a(Object o) => SlideTransition(position: o);',
    path: 'test/a_test.dart',
  ),
];
