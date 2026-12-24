import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

const _widgets = r'''
class Key {
  const Key(String value);
}

class Widget {
  const Widget({Key? key});
}

class BuildContext {}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
}

abstract class State<T extends StatefulWidget> {
  T get widget => throw 0;
  Widget build(BuildContext context);
}

mixin AutomaticKeepAliveClientMixin<T extends StatefulWidget> on State<T> {
  bool get wantKeepAlive;
}

class Text extends Widget {
  const Text(String data);
}

class Center extends Widget {
  const Center({Widget? child});
}

class Padding extends Widget {
  const Padding({Widget? child});
}

class SafeArea extends Widget {
  const SafeArea({Widget? child});
}

class Column extends Widget {
  const Column({List<Widget> children = const []});
}

class SizedBox extends Widget {
  const SizedBox({double? height, Widget? child});
}

class Icon extends Widget {
  const Icon({double? size});
}

class Builder extends Widget {
  const Builder({required Widget Function(BuildContext context) builder});
}

class CircularProgressIndicator extends Widget {
  const CircularProgressIndicator();
}

class TickerMode extends Widget {
  const TickerMode({required bool enabled, required Widget child});
}

class Offstage extends Widget {
  const Offstage({bool offstage = true, Widget? child});
}

class Visibility extends Widget {
  const Visibility({
    required Widget child,
    Widget replacement = const SizedBox(),
    bool visible = true,
    bool maintainState = false,
    bool maintainAnimation = false,
  });
  const Visibility.maintain({required Widget child, bool visible = true});
}

class IndexedStack extends Widget {
  const IndexedStack({int? index = 0, List<Widget> children = const []});
}

class AppBar extends Widget {
  const AppBar({Widget? bottom});
}

class Scaffold extends Widget {
  const Scaffold({Widget? appBar, Widget? body, Widget? bottomNavigationBar});
}

class NavigationBar extends Widget {
  const NavigationBar({int selectedIndex = 0, List<Widget> destinations = const []});
}

class BottomNavigationBar extends Widget {
  const BottomNavigationBar({int currentIndex = 0, List<Widget> items = const []});
}

class TabController {
  int get index => 0;
}

class TabBar extends Widget {
  const TabBar({TabController? controller, List<Widget> tabs = const []});
}

class TabBarView extends Widget {
  const TabBarView({TabController? controller, required List<Widget> children});
}
''';

const _goRouter = r'''
import 'package:flutter/widgets.dart';

class GoRouterState {}

class ShellRoute {
  ShellRoute({
    Widget Function(BuildContext context, GoRouterState state, Widget child)? builder,
    List<Object> routes = const [],
  });
}

class StatefulShellRoute {
  StatefulShellRoute.indexedStack({
    Widget Function(BuildContext context, GoRouterState state, Widget child)? builder,
    List<Object> branches = const [],
  });
}
''';

const _riverpod = r'''
abstract class Ref {
  T watch<T>(Object provider);
  T read<T>(Object provider);
  void keepAlive();
  void onDispose(void Function() callback);
}

sealed class AsyncValue<T> {
  const AsyncValue();
  bool get isLoading => false;
  bool get isReloading => false;
  bool get isRefreshing => false;
  bool get hasValue => false;
  bool get hasError => false;
  T? get value => null;
  T get requireValue => throw StateError('synthetic');
  Object? get error => null;
}

final class AsyncData<T> extends AsyncValue<T> {
  const AsyncData();
}

final class AsyncError<T> extends AsyncValue<T> {
  const AsyncError();
}

final class AsyncLoading<T> extends AsyncValue<T> {
  const AsyncLoading();
}
''';

const _flutterRiverpod = r'''
import 'package:flutter/widgets.dart';
import 'package:riverpod/riverpod.dart';

export 'package:riverpod/riverpod.dart';

abstract class WidgetRef {
  T watch<T>(Object provider);
}

abstract class ConsumerWidget extends StatelessWidget {
  const ConsumerWidget({super.key});
  @override
  Widget build(BuildContext context, [WidgetRef? ref]);
}

class Consumer extends Widget {
  const Consumer({required Widget Function(BuildContext context, WidgetRef ref) builder});
}
''';

const _riverpodAnnotation = r'''
class Riverpod {
  const Riverpod({this.keepAlive = false});
  final bool keepAlive;
}

const riverpod = Riverpod();

class ProviderFor {
  const ProviderFor(this.value);
  final Object value;
}
''';

void addTabAppPackages(AnalysisRuleTest test) {
  test.newPackage('flutter')
    ..addFile('lib/widgets.dart', _widgets)
    ..addFile('lib/material.dart', "export 'widgets.dart';\n");
  test.newPackage('go_router').addFile('lib/go_router.dart', _goRouter);
  test.newPackage('riverpod').addFile('lib/riverpod.dart', _riverpod);
  test.newPackage('flutter_riverpod').addFile('lib/flutter_riverpod.dart', _flutterRiverpod);
  test
      .newPackage('riverpod_annotation')
      .addFile('lib/riverpod_annotation.dart', _riverpodAnnotation);
}
