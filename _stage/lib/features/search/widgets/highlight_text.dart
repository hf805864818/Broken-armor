import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';

/// 命中区间高亮：把 `TextRange` 列表映射成 TextSpan（§14.1 屏 05）。
class HighlightText extends StatelessWidget {
  const HighlightText({
    super.key,
    required this.text,
    required this.ranges,
    required this.style,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  });

  final String text;
  final List<TextRange> ranges;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (ranges.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final marks = <TextStyle>[
      style.copyWith(
        color: t.mint,
        fontWeight: FontWeight.w700,
        backgroundColor: t.mint.withValues(alpha: t.isDark ? 0.16 : 0.14),
      ),
    ];

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final r in ranges) {
      final start = r.start.clamp(0, text.length);
      final end = r.end.clamp(0, text.length);
      if (start >= end || start < cursor) continue;
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      spans.add(TextSpan(text: text.substring(start, end), style: marks.first));
      cursor = end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
