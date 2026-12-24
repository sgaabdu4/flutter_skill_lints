const motionDartUiStub = r'''
enum TargetPlatform { android, iOS }

class Duration {}
''';

const motionFlutterStub = r'''
enum TargetPlatform { android, iOS, macOS }

class Key {
  const Key(String value);
}
class ValueKey<T> extends Key {
  const ValueKey(T value) : super('');
}
class BuildContext {}
class Widget {
  const Widget({Key? key});
}
class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
}
class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
}
abstract class State<T extends StatefulWidget> {
  T get widget => throw 0;
  void setState(void Function() fn) {}
}
class ValueNotifier<T> {
  ValueNotifier(this.value);
  T value;
}
ValueNotifier<T> useState<T>(T initial) => ValueNotifier<T>(initial);

class Text extends Widget {
  const Text(String data, {super.key, TextStyle? style});
}
class IconData {
  const IconData(int codePoint);
}
class Icons {
  static const IconData expandMore = IconData(1);
  static const IconData fullscreen = IconData(2);
  static const IconData open_in_full = IconData(3);
}
class Icon extends Widget {
  const Icon(IconData icon, {super.key, Object? color, double? size});
}
class TextStyle {
  const TextStyle();
}
class SizedBox extends Widget {
  const SizedBox({super.key, double? height, Widget? child});
  const SizedBox.shrink({super.key});
}
class Padding extends Widget {
  const Padding({super.key, Object? padding, Widget? child});
}
class Center extends Widget {
  const Center({super.key, Widget? child});
}
class Expanded extends Widget {
  const Expanded({super.key, required Widget child});
}
class Row extends Widget {
  const Row({super.key, List<Widget> children = const []});
}
class Column extends Widget {
  const Column({super.key, List<Widget> children = const []});
}
class IndexedStack extends Widget {
  const IndexedStack({super.key, List<Widget> children = const []});
}
class IconButton extends Widget {
  const IconButton({
    super.key,
    required void Function()? onPressed,
    required Widget icon,
    String? tooltip,
  });
}
class Semantics extends Widget {
  const Semantics({super.key, String? label, Widget? child});
}
class TextButton extends Widget {
  const TextButton({super.key, required void Function()? onPressed, required Widget child});
}
class InkWell extends Widget {
  const InkWell({super.key, void Function()? onTap, Widget? child});
}
class GestureDetector extends Widget {
  const GestureDetector({super.key, void Function()? onTap, Widget? child});
}
class ExpansionTile extends Widget {
  const ExpansionTile({super.key, required Widget title, List<Widget> children = const []});
}
class Hero extends Widget {
  const Hero({super.key, required Object tag, required Widget child});
}
class ListView extends Widget {
  ListView({super.key, List<Widget> children = const []});
  ListView.builder({
    super.key,
    int? itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
  });
}
class PageView extends Widget {
  PageView.builder({super.key, required Widget Function(BuildContext, int) itemBuilder});
}

abstract class ImageProvider<T> {
  const ImageProvider();
}
class NetworkImage extends ImageProvider<NetworkImage> {
  const NetworkImage(String url);
}
class AssetImage extends ImageProvider<AssetImage> {
  const AssetImage(String name);
}
class File {
  const File(String path);
}
class Image extends StatefulWidget {
  const Image({super.key, required ImageProvider image, bool gaplessPlayback = false});
  Image.network(
    String src, {
    super.key,
    int? cacheWidth,
    int? cacheHeight,
    bool useLogicalCacheSize = false,
    bool gaplessPlayback = false,
  });
  Image.asset(String name, {super.key, bool gaplessPlayback = false});
  Image.file(File file, {super.key, int? cacheWidth, bool gaplessPlayback = false});
}

class Curve {
  const Curve();
}
class Curves {
  static const Curve easeIn = Curve();
  static const Curve linear = Curve();
}
class Easing {
  static const Curve standard = Curve();
}
class Durations {
  static const Duration short2 = Duration(milliseconds: 100);
  static const Duration medium2 = Duration(milliseconds: 300);
}
class Interval extends Curve {
  const Interval(double begin, double end, {Curve curve = const Curve()});
}
class Animation<T> {
  const Animation();
}
class AlwaysStoppedAnimation<T> extends Animation<T> {
  const AlwaysStoppedAnimation(T value);
}
class TickerProvider {}
class AnimationController extends Animation<double> {
  AnimationController({Duration? duration, Duration? reverseDuration, TickerProvider? vsync});
  void animateTo(double target, {Duration? duration, Curve curve = const Curve()}) {}
  void animateWith(Object simulation) {}
}
class SpringSimulation {
  const SpringSimulation(Object spring, double start, double end, double velocity);
}
class ScrollController {
  Future<void> animateTo(double offset, {required Duration duration, required Curve curve}) async {}
}
class CurvedAnimation extends Animation<double> {
  CurvedAnimation({required Animation<double> parent, required Curve curve});
}
class ImplicitlyAnimatedWidget extends StatefulWidget {
  const ImplicitlyAnimatedWidget({super.key, required Duration duration, Curve curve = const Curve()});
}
class AnimatedContainer extends ImplicitlyAnimatedWidget {
  const AnimatedContainer({super.key, required super.duration, super.curve, Widget? child});
}
class AnimatedOpacity extends ImplicitlyAnimatedWidget {
  const AnimatedOpacity({super.key, required super.duration, super.curve, required double opacity, Widget? child});
}
class AnimatedSwitcher extends StatefulWidget {
  const AnimatedSwitcher({super.key, required Duration duration, Curve switchInCurve = const Curve(), Widget? child});
}
class FadeTransition extends Widget {
  const FadeTransition({super.key, required Animation<double> opacity, Widget? child});
}
class SlideTransition extends Widget {
  const SlideTransition({super.key, required Object position, Widget? child});
}
class ScaleTransition extends Widget {
  const ScaleTransition({super.key, required Object scale, Widget? child});
}
class RotationTransition extends Widget {
  const RotationTransition({super.key, required Object turns, Widget? child});
}
class MediaQueryData {
  bool get disableAnimations => false;
}
class MediaQuery {
  static bool reduceMotionOf(BuildContext context) => false;
  static bool disableAnimationsOf(BuildContext context) => false;
  static MediaQueryData of(BuildContext context) => MediaQueryData();
}

class PageTransitionsBuilder {
  const PageTransitionsBuilder();
}
class ZoomPageTransitionsBuilder extends PageTransitionsBuilder {
  const ZoomPageTransitionsBuilder();
}
class PredictiveBackPageTransitionsBuilder extends PageTransitionsBuilder {
  const PredictiveBackPageTransitionsBuilder();
}
class PageTransitionsTheme {
  const PageTransitionsTheme({Map<TargetPlatform, PageTransitionsBuilder> builders = const {}});
}
''';

const motionGoRouterStub = r'''
class Page<T> {
  const Page();
}
class CustomTransitionPage<T> extends Page<T> {
  const CustomTransitionPage({
    Object? child,
    Duration transitionDuration = const Duration(milliseconds: 300),
    Object? transitionsBuilder,
  });
}
class NoTransitionPage<T> extends CustomTransitionPage<T> {
  const NoTransitionPage({super.child});
}
class RouteBase {
  const RouteBase();
}
class GoRoute extends RouteBase {
  const GoRoute({
    required String path,
    Object? builder,
    Object? pageBuilder,
    Object? redirect,
    List<RouteBase> routes = const [],
  });
}
class ShellRoute extends RouteBase {
  const ShellRoute({Object? builder, List<RouteBase> routes = const []});
}
class StatefulShellBranch {
  const StatefulShellBranch({List<RouteBase> routes = const []});
}
class StatefulShellRoute extends RouteBase {
  StatefulShellRoute.indexedStack({Object? builder, List<StatefulShellBranch> branches = const []});
}
class GoRouter {
  GoRouter({List<RouteBase> routes = const []});
}
class TypedRoute<T> {
  const TypedRoute();
}
class TypedGoRoute<T> extends TypedRoute<T> {
  const TypedGoRoute({required String path, List<TypedRoute<Object>> routes = const []});
}
class TypedStatefulShellBranch<T> {
  const TypedStatefulShellBranch({List<TypedRoute<Object>> routes = const []});
}
class TypedStatefulShellRoute<T> extends TypedRoute<T> {
  const TypedStatefulShellRoute({List<TypedStatefulShellBranch<Object>> branches = const []});
}
class GoRouteData {
  const GoRouteData();
}
''';
