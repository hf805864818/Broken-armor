import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/image_preview.dart';
import 'news_card.dart';

/// 正文里的裸链接（顶层常量，测试与详情页共用）。
///
/// 刻意排除成对括号与中文标点：语料里常见「见 https://a.b/c 。」这种写法，
/// 链接后面紧跟中文句号，不能把它吃进 URL。
final RegExp kNewsUrlPattern = RegExp(r'https?://[^\s<>()\[\]（）【】，。；、]+');

/// 抽出正文中所有链接（去重保序），尾部英文标点逐个回退。
List<String> extractNewsUrls(String text) {
  final List<String> out = <String>[];
  for (final RegExpMatch m in kNewsUrlPattern.allMatches(text)) {
    final String url = _trimUrl(m.group(0) ?? '');
    if (url.isEmpty) continue;
    if (!out.contains(url)) out.add(url);
  }
  return out;
}

String _trimUrl(String raw) {
  String url = raw;
  const String tail = ',.;:!?';
  while (url.isNotEmpty && tail.contains(url[url.length - 1])) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

enum NewsBlockKind { heading, bullet, paragraph, code, image }

/// 一个已解析的块：`level` 只对 heading 有意义（1 = `#`，2 = `##`）。
/// `alt` 只对 image 有意义（markdown 的 `![alt]` 或 `<img alt="...">`）。
class NewsBlock {
  const NewsBlock(this.kind, this.text, {this.level = 0, this.alt = ''});

  final NewsBlockKind kind;
  final String text;
  final int level;
  final String alt;
}

/// markdown 图片：`![alt](url)`，行内出现也认。
final RegExp _kMdImage = RegExp(r'!\[([^\]]*)\]\(\s*([^)\s]+)\s*\)');

/// 内联 HTML 图片：`<img src="..." alt="...">`，属性顺序任意。
final RegExp _kHtmlImg = RegExp(r'<img\b[^>]*>', caseSensitive: false);
final RegExp _kAttrSrc = RegExp(r'''src\s*=\s*["']([^"']+)["']''', caseSensitive: false);
final RegExp _kAttrAlt = RegExp(r'''alt\s*=\s*["']([^"']*)["']''', caseSensitive: false);

/// 从一行里抽出所有图片，返回剥掉图片标记后的剩余文字。
///
/// 顶层函数，`parseNewsBody` 与测试共用；纯字符串，不碰 BuildContext。
({List<NewsBlock> images, String rest}) extractImages(String line) {
  final List<NewsBlock> images = <NewsBlock>[];
  String rest = line;

  for (final RegExpMatch m in _kMdImage.allMatches(line)) {
    final String url = (m.group(2) ?? '').trim();
    if (url.isEmpty) continue;
    images.add(NewsBlock(NewsBlockKind.image, url, alt: (m.group(1) ?? '').trim()));
  }
  if (images.isNotEmpty) rest = rest.replaceAll(_kMdImage, ' ');

  for (final RegExpMatch tag in _kHtmlImg.allMatches(rest)) {
    final String raw = tag.group(0) ?? '';
    final String url = (_kAttrSrc.firstMatch(raw)?.group(1) ?? '').trim();
    if (url.isEmpty) continue;
    images.add(
      NewsBlock(
        NewsBlockKind.image,
        url,
        alt: (_kAttrAlt.firstMatch(raw)?.group(1) ?? '').trim(),
      ),
    );
  }
  if (images.isNotEmpty) rest = rest.replaceAll(_kHtmlImg, ' ');

  return (images: images, rest: rest.replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim());
}

/// 极简 markdown：`#` 标题、`-` / `*` 列表、``` 代码围栏、`![]()` / `<img>`
/// 图片，其余按段落。图片块排在它所在行的位置；同一行图片后面的文字继续算段落。
///
/// 顶层函数，测试直接调用；不依赖 BuildContext。
List<NewsBlock> parseNewsBody(String body) {
  final List<NewsBlock> blocks = <NewsBlock>[];
  final List<String> para = <String>[];
  final List<String> fence = <String>[];
  bool inCode = false;

  void flushParagraph() {
    if (para.isEmpty) return;
    blocks.add(NewsBlock(NewsBlockKind.paragraph, para.join('\n')));
    para.clear();
  }

  for (final String rawLine in body.split('\n')) {
    final String line = rawLine.trimRight();
    if (line.startsWith('```')) {
      if (inCode) {
        blocks.add(NewsBlock(NewsBlockKind.code, fence.join('\n')));
        fence.clear();
        inCode = false;
      } else {
        flushParagraph();
        inCode = true;
      }
      continue;
    }
    if (inCode) {
      fence.add(rawLine);
      continue;
    }
    final String text = line.trim();
    if (text.isEmpty) {
      flushParagraph();
      continue;
    }
    if (text.contains('<img') || text.contains('![')) {
      final ({List<NewsBlock> images, String rest}) found = extractImages(text);
      if (found.images.isNotEmpty) {
        flushParagraph();
        blocks.addAll(found.images);
        if (found.rest.isNotEmpty) {
          if (found.rest.startsWith('#')) {
            int level = 0;
            while (level < found.rest.length && found.rest[level] == '#') {
              level++;
            }
            blocks.add(
              NewsBlock(
                NewsBlockKind.heading,
                found.rest.substring(level).trim(),
                level: level,
              ),
            );
          } else if (found.rest.startsWith('- ') || found.rest.startsWith('* ')) {
            blocks.add(
              NewsBlock(NewsBlockKind.bullet, found.rest.substring(2).trim()),
            );
          } else {
            para.add(found.rest);
          }
        }
        continue;
      }
    }
    if (text.startsWith('#')) {
      flushParagraph();
      int level = 0;
      while (level < text.length && text[level] == '#') {
        level++;
      }
      blocks.add(
        NewsBlock(NewsBlockKind.heading, text.substring(level).trim(), level: level),
      );
      continue;
    }
    if (text.startsWith('- ') || text.startsWith('* ')) {
      flushParagraph();
      blocks.add(NewsBlock(NewsBlockKind.bullet, text.substring(2).trim()));
      continue;
    }
    para.add(text);
  }
  if (inCode && fence.isNotEmpty) {
    blocks.add(NewsBlock(NewsBlockKind.code, fence.join('\n')));
  }
  flushParagraph();
  return blocks;
}

/// 新闻详情正文：分块渲染 + 行内链接可点（外部浏览器）。
class NewsBody extends StatefulWidget {
  const NewsBody({super.key, required this.body});

  final String body;

  @override
  State<NewsBody> createState() => _NewsBodyState();
}

class _NewsBodyState extends State<NewsBody> {
  List<NewsBlock> _blocks = const <NewsBlock>[];
  final Map<String, TapGestureRecognizer> _recognizers =
      <String, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    _rebuild();
  }

  @override
  void didUpdateWidget(covariant NewsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.body != widget.body) _rebuild();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final TapGestureRecognizer r in _recognizers.values) {
      r.dispose();
    }
    _recognizers.clear();
  }

  void _rebuild() {
    _disposeRecognizers();
    _blocks = parseNewsBody(widget.body);
  }

  TapGestureRecognizer _recognizer(String url) {
    return _recognizers.putIfAbsent(url, () {
      final TapGestureRecognizer r = TapGestureRecognizer();
      r.onTap = () => openNewsUrl(url);
      return r;
    });
  }

  /// 把一行文本切成「普通文本 / 链接」两种 span，链接懒建 recognizer。
  List<InlineSpan> _spans(String text) {
    final t = context.tokens;
    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;
    for (final RegExpMatch m in kNewsUrlPattern.allMatches(text)) {
      final String url = _trimUrl(m.group(0) ?? '');
      if (url.isEmpty) continue;
      final int start = m.start;
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: t.azure,
            decoration: TextDecoration.underline,
            decorationColor: t.azure.withValues(alpha: 0.6),
          ),
          recognizer: _recognizer(url),
        ),
      );
      cursor = start + url.length;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = <Widget>[];
    for (int i = 0; i < _blocks.length; i++) {
      if (i > 0) children.add(SizedBox(height: _gap(_blocks[i - 1], _blocks[i])));
      children.add(_blockView(_blocks[i]));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  /// 块间距：标题前留白多、列表项之间留白少。
  double _gap(NewsBlock prev, NewsBlock next) {
    final double s = context.s;
    if (next.kind == NewsBlockKind.heading) return 20 * s;
    if (prev.kind == NewsBlockKind.bullet && next.kind == NewsBlockKind.bullet) {
      return 8 * s;
    }
    if (prev.kind == NewsBlockKind.code || next.kind == NewsBlockKind.code) {
      return 14 * s;
    }
    if (prev.kind == NewsBlockKind.image || next.kind == NewsBlockKind.image) {
      return 14 * s;
    }
    return 12 * s;
  }

  Widget _blockView(NewsBlock b) {
    final t = context.tokens;
    final double s = context.s;

    switch (b.kind) {
      case NewsBlockKind.heading:
        return Padding(
          padding: EdgeInsetsDirectional.only(top: 4 * s, bottom: 2 * s),
          child: Text(
            b.text,
            style: b.level <= 1
                ? AppType.h3(s, t.ink)
                : AppType.cardTitle(s, t.ink),
          ),
        );
      case NewsBlockKind.bullet:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: EdgeInsetsDirectional.only(top: 8 * s, end: 10 * s),
              child: Container(
                width: 6 * s,
                height: 6 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.mint,
                ),
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(children: _spans(b.text)),
                style: AppType.prose(s, t.inkSoft),
              ),
            ),
          ],
        );
      case NewsBlockKind.paragraph:
        return Text.rich(
          TextSpan(children: _spans(b.text)),
          style: AppType.prose(s, t.inkSoft),
        );
      case NewsBlockKind.code:
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(16 * s),
          decoration: BoxDecoration(
            color: t.bg.withValues(alpha: t.isDark ? 0.62 : 0.06),
            borderRadius: BorderRadius.circular(R.tile * s),
            border: Border.all(color: t.line.withValues(alpha: 0.7)),
          ),
          child: Text(
            b.text,
            style: AppType.mono(s, t.inkSoft).copyWith(height: 1.5),
          ),
        );
      case NewsBlockKind.image:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showImagePreview(context, b.text, alt: b.alt),
          child: Stack(
            children: <Widget>[
              AspectRatio(
                aspectRatio: 16 / 10,
                child: newsImageWidget(b.text, alt: b.alt),
              ),
              // 右下角放大角标：告诉用户这张图能点开。
              PositionedDirectional(
                end: 8 * s,
                bottom: 8 * s,
                child: Container(
                  padding: EdgeInsets.all(6 * s),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.42),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.zoom_out_map_rounded,
                    size: 15 * s,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}
