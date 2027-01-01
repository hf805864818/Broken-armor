import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageRoute;
import 'package:material_ui/material_ui.dart';

import '../features/detail/detail_page.dart';
import '../features/favorites/favorites_page.dart';
import '../features/home/home_page.dart';
import '../features/news/news_detail_page.dart';
import '../features/news/news_page.dart';
import '../features/settings/settings_page.dart';
import '../features/shell/root_shell.dart';

/// 路由表（`onGenerateRoute`，不引 go_router，§14.2）。
abstract final class AppRouter {
  static const String root = '/home';
  static const String home = '/home';
  static const String news = '/news';
  static const String favorites = '/favorites';
  static const String settings = '/settings';

  /// 详情页：`/entry/<slug>`
  static String entry(String slug) => '/entry/$slug';

  /// 单条动态详情：`/newsitem/<id>`
  static const String newsItemPrefix = '/newsitem/';
  static String newsItem(String id) => '$newsItemPrefix$id';

  /// 4 个 tab 的顺序即 ShellBar 的索引。
  static const List<String> tabs = <String>[home, news, favorites, settings];

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? root;

    if (name == home) {
      return _page(const RootShell(), settings);
    }
    if (name == news) {
      return _page(const RootShell(initialIndex: 1), settings);
    }
    if (name == favorites) {
      return _page(const RootShell(initialIndex: 2), settings);
    }
    if (name == settings) {
      return _page(const RootShell(initialIndex: 3), settings);
    }
    if (name.startsWith('/entry/')) {
      final slug = name.substring('/entry/'.length);
      if (slug.isEmpty) return _page(const RootShell(), settings);
      return _detail(DetailPage(slug: slug), settings);
    }
    if (name.startsWith(newsItemPrefix)) {
      final id = name.substring(newsItemPrefix.length);
      if (id.isEmpty) return _page(const RootShell(initialIndex: 1), settings);
      return _detail(NewsDetailPage(id: id), settings);
    }

    return _page(const RootShell(), settings);
  }

  static PageRoute<T> _page<T>(Widget child, RouteSettings settings) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) => child,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondary,
        Widget child,
      ) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.fastEaseInToSlowEaseOut,
          reverseCurve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.16, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  /// 两条详情路由走原生 Cupertino 转场：自带 iOS 左侧边缘右滑返回手势。
  ///
  /// tab 之间仍然走 [_page]——四个 tab 是平级替换（`pushReplacementNamed`），
  /// 整屏横滑会让人误以为是层级跳转。
  static PageRoute<T> _detail<T>(Widget child, RouteSettings settings) {
    return CupertinoPageRoute<T>(
      settings: settings,
      builder: (BuildContext context) => child,
    );
  }

  /// 首页之外的 tab 用这个跳转（保持底栏）。
  static void go(BuildContext context, String route) {
    if (ModalRoute.of(context)?.settings.name == route) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  /// 详情页 push（无底栏）。
  static Future<void> openEntry(BuildContext context, String slug) {
    return Navigator.of(context).pushNamed(entry(slug));
  }

  /// 新闻详情 push（无底栏）。
  static Future<void> openNewsItem(BuildContext context, String id) {
    return Navigator.of(context).pushNamed(newsItem(id));
  }
}

/// 供 4 个页面在 `onGenerateRoute` 之外复用的构造入口（测试用）。
Widget buildTabPage(int index) => switch (index) {
      1 => const NewsPage(),
      2 => const FavoritesPage(),
      3 => const SettingsPage(),
      _ => const HomePage(),
    };
