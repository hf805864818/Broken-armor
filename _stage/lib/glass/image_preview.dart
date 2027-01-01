import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import '../core/theme/typography.dart';
import '../core/util/design_scale.dart';

/// 正文图片的来源判定：`assets/` 走打包资源，`http(s)` 走网络，其余当占位。
bool isAssetImage(String src) => src.startsWith('assets/');

bool isNetworkImage(String src) =>
    src.startsWith('http://') || src.startsWith('https://');

/// 正文内联图片：带圆角、加载骨架、失败兜底，永不因一张图崩掉整页。
Widget newsImageWidget(
  String src, {
  BoxFit fit = BoxFit.cover,
  double? radius,
  String alt = '',
}) {
  return Builder(
    builder: (BuildContext context) {
      final double s = context.s;
      final double r = radius ?? R.tile * s;
      return ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: _imageBody(context, src, fit, alt),
      );
    },
  );
}

Widget _imageBody(BuildContext context, String src, BoxFit fit, String alt) {
  final t = context.tokens;
  final double s = context.s;

  Widget placeholder(IconData icon) => Container(
        color: t.glassTint,
        alignment: Alignment.center,
        child: Icon(icon, size: 34 * s, color: t.dim2),
      );

  if (isAssetImage(src)) {
    return Image.asset(
      src,
      fit: fit,
      errorBuilder: (BuildContext c, Object e, StackTrace? st) =>
          placeholder(Icons.broken_image_rounded),
    );
  }
  if (isNetworkImage(src)) {
    return Image.network(
      src,
      fit: fit,
      loadingBuilder: (BuildContext c, Widget child, ImageChunkEvent? p) {
        if (p == null) return child;
        final double? total = p.expectedTotalBytes?.toDouble();
        final double done = total == null || total <= 0
            ? 0
            : (p.cumulativeBytesLoaded / total).clamp(0.0, 1.0);
        return Container(
          color: t.glassTint,
          alignment: Alignment.center,
          child: SizedBox(
            width: 28 * s,
            height: 28 * s,
            child: CircularProgressIndicator(
              value: total == null || total <= 0 ? null : done,
              strokeWidth: 2.4 * s,
              color: t.mint,
            ),
          ),
        );
      },
      errorBuilder: (BuildContext c, Object e, StackTrace? st) =>
          placeholder(Icons.wifi_off_rounded),
    );
  }
  return placeholder(Icons.image_not_supported_rounded);
}

/// 全屏看图：黑底 + 双指缩放（最大 4×）+ 点任意处退出。
///
/// 刻意不用 Hero：同一段正文里可能出现两张同 url 的图，tag 会撞。
Future<void> showImagePreview(
  BuildContext context,
  String src, {
  String alt = '',
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (BuildContext c, Animation<double> a, Animation<double> b) =>
          _ImagePreviewPage(src: src, alt: alt),
      transitionsBuilder:
          (BuildContext c, Animation<double> a, Animation<double> b, Widget w) =>
              FadeTransition(opacity: a, child: w),
    ),
  );
}

class _ImagePreviewPage extends StatelessWidget {
  const _ImagePreviewPage({required this.src, required this.alt});

  final String src;
  final String alt;

  @override
  Widget build(BuildContext context) {
    final double s = context.s;
    final double topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: InteractiveViewer(
                maxScale: 4,
                minScale: 1,
                clipBehavior: Clip.none,
                child: Center(
                  child: SizedBox(
                    width: MediaQuery.sizeOf(context).width,
                    child: newsImageWidget(
                      src,
                      fit: BoxFit.contain,
                      radius: 0,
                      alt: alt,
                    ),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: topInset + 8 * s,
            end: 14 * s,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 40 * s,
                height: 40 * s,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 22 * s,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          if (alt.isNotEmpty)
            PositionedDirectional(
              start: 20 * s,
              end: 20 * s,
              bottom: MediaQuery.paddingOf(context).bottom + 24 * s,
              child: Text(
                alt,
                textAlign: TextAlign.center,
                style: AppType.note(s, Colors.white).copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
