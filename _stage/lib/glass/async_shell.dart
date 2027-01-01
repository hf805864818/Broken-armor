import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import '../core/theme/typography.dart';
import 'glass_surface.dart';

/// 三态异步壳（§14.3）：skeleton / error / data。
sealed class Async<T> {
  const Async();
  const factory Async.loading() = AsyncLoading<T>;
  const factory Async.data(T value) = AsyncData<T>;
  const factory Async.error(String message, {Object? cause}) = AsyncError<T>;

  bool get isLoading => this is AsyncLoading<T>;
  T? get valueOrNull => this is AsyncData<T> ? (this as AsyncData<T>).value : null;
}

class AsyncLoading<T> extends Async<T> {
  const AsyncLoading();
}

class AsyncData<T> extends Async<T> {
  const AsyncData(this.value);
  final T value;
}

class AsyncError<T> extends Async<T> {
  const AsyncError(this.message, {this.cause});
  final String message;
  final Object? cause;
}

class AsyncShell<T> extends StatelessWidget {
  const AsyncShell({
    super.key,
    required this.state,
    required this.builder,
    this.skeleton,
    this.onRetry,
    this.retryLabel = '重试',
    this.errorTitle = '出错了',
  });

  final Async<T> state;
  final Widget Function(BuildContext context, T value) builder;
  final Widget? skeleton;
  final VoidCallback? onRetry;
  final String retryLabel;
  final String errorTitle;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      AsyncLoading<T>() => skeleton ?? const AppSkeleton(),
      AsyncError<T>(:final String message) => AppErrorView(
          title: errorTitle,
          message: message,
          onRetry: onRetry,
          retryLabel: retryLabel,
        ),
      AsyncData<T>(:final T value) => builder(context, value),
    };
  }
}

/// 骨架屏：三条玻璃占位，带呼吸透明。
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({super.key, this.rows = 4});

  final int rows;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext ctx, Widget? _) {
        final a = 0.28 + 0.28 * _c.value;
        return ListView.separated(
          padding: EdgeInsetsDirectional.fromSTEB(40 * s, 24 * s, 40 * s, 160 * s),
          itemCount: widget.rows,
          separatorBuilder: (_, __) => SizedBox(height: 14 * s),
          itemBuilder: (BuildContext ctx, int i) => Container(
            height: 96 * s,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(R.card),
              color: t.ink.withValues(alpha: a * 0.08),
              border: Border.all(color: t.border),
            ),
          ),
        );
      },
    );
  }
}

/// 错误态：图标 + 标题 + 说明 + 重试。
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = '重试',
    this.icon = Icons.error_outline_rounded,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 48 * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GlassSurface(
              radius: 28 * 1.0,
              enableBlur: false,
              highlightSide: GlassHighlight.top,
              padding: EdgeInsets.all(20 * s),
              child: Icon(icon, size: 34 * s, color: t.rose),
            ),
            SizedBox(height: 18 * s),
            Text(title, style: AppType.h3(s, t.ink)),
            SizedBox(height: 8 * s),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.sub(s, t.dim),
            ),
            if (onRetry != null) ...<Widget>[
              SizedBox(height: 20 * s),
              GlassSurface(
                radius: 30,
                enableBlur: false,
                highlightSide: GlassHighlight.top,
                onTap: onRetry,
                padding: EdgeInsetsDirectional.symmetric(horizontal: 26 * s, vertical: 12 * s),
                child: Text(retryLabel, style: AppType.tag(s, t.mint)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 空态：为某屏定制图标 + 文案。
class AppEmptyView extends StatelessWidget {
  const AppEmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inbox_rounded,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 60 * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 46 * s, color: t.dim2),
            SizedBox(height: 16 * s),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.sub(s, t.dim),
            ),
            if (action != null) ...<Widget>[
              SizedBox(height: 18 * s),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
