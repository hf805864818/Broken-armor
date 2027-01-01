/// 语料清洗：把抓取时带出来的导出头部剥掉，只留提示词正文。
///
/// 语料里的 .md 有两种形态：约 1570 条是第三方导出器抓的，开头带一段
/// `GPT URL:` / `GPT logo: <img …>` / `GPT Title:` / `GPT Description:` /
/// `GPT instructions:` 的元数据，真正的正文包在 ```markdown 围栏里；
/// 剩下两百多条是干净正文。manifest 里那些条目的 `summary` 也被写成了
/// 头部原文，所以卡片副行会直接显示 URL 与 img 标签 —— 正文和摘要要一起洗。
///
/// 这里只做纯函数，不碰文件与 Flutter，方便单测。
class GptHead {
  const GptHead({
    this.body = '',
    this.title = '',
    this.description = '',
    this.author = '',
    this.url = '',
  });

  /// 剥完头部与残片后的正文；全空表示这条只有头部可用。
  final String body;

  /// 头部的 `GPT Title:`；没有则为空。
  final String title;

  /// 头部的 `GPT Description:`（已去掉 ` - By 作者` 尾巴）。
  final String description;

  /// 头部描述尾巴上的作者名。
  final String author;

  /// 头部里的来源链接。
  final String url;
}

abstract final class CorpusClean {
  /// 头部才有的几个记号。命中任一即认为这条需要 parse。
  /// 注意大小写：`Grimoire` 那种导出器写的是全小写 `GPT url:` / `GPT title:`。
  static bool looksRaw(String raw) {
    final String low = raw.toLowerCase();
    return low.contains('gpt url:') ||
        low.contains('gpt instructions:') ||
        low.contains('gpt instructions (') ||
        low.contains('gpt logo:') ||
        raw.contains('<img');
  }

  /// 摘要是否需要重算（manifest 里的 summary 常是头部原文）。
  static bool looksDirtySummary(String summary) {
    final String low = summary.toLowerCase();
    return low.contains('gpt url:') ||
        low.contains('gpt logo:') ||
        low.contains('gpt title:') ||
        low.contains('gpt description:') ||
        summary.contains('<img');
  }

  /// 拆解一条语料：头部字段 + 干净正文。
  ///
  /// 幂等：`parse(parse(x).body).body == parse(x).body`。
  static GptHead parse(String raw) {
    // 干净条目直接原样返回，省掉对两千条做一次切行。
    if (!looksRaw(raw)) return GptHead(body: raw);

    final List<String> lines = raw.split('\n');
    String url = '';
    String title = '';
    String description = '';
    String author = '';
    int instrAt = -1;
    int kbAt = -1;
    int lastHead = -1;

    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i].trim();
      if (line.isEmpty) continue;
      final String low = line.toLowerCase();

      if (low.startsWith('gpt url:')) {
        if (url.isEmpty) url = _after(line, 'GPT URL:');
        lastHead = i;
        continue;
      }
      if (low.startsWith('gpt logo:') || line.contains('<img')) {
        lastHead = i;
        continue;
      }
      if (low.startsWith('gpt title:')) {
        if (title.isEmpty) title = _after(line, 'GPT Title:');
        lastHead = i;
        continue;
      }
      if (low.startsWith('gpt description:')) {
        final String value = _after(line, 'GPT Description:');
        if (description.isEmpty) {
          const String sep = ' - By ';
          final int at = value.lastIndexOf(sep);
          if (at > 0) {
            description = value.substring(0, at).trim();
            author = value.substring(at + sep.length).trim();
          } else {
            description = value;
          }
        }
        lastHead = i;
        continue;
      }
      if (low.startsWith('gpt instructions:') || low.startsWith('gpt instructions (')) {
        instrAt = i;
        lastHead = i;
        break;
      }
      if (low.startsWith('gpt kb files list')) {
        kbAt = i;
        lastHead = i;
        break;
      }
      // 还有 `GPT Protected: Yes`、`GPT instructions (English):` 这类没料到的头部键。
      // 它们是头部的一部分，跳过继续扫，别在这里把头部当正文收尾。
      if (_headerKey.hasMatch(line)) {
        lastHead = i;
        continue;
      }

      // 头部之外的普通行：头部到此为止。
      break;
    }

    final int from = instrAt >= 0 ? instrAt + 1 : (lastHead >= 0 ? lastHead + 1 : 0);
    // `GPT instructions:` 那行已经 break 出来了，知识库清单要再往后找一趟。
    if (kbAt < 0) {
      for (int i = from; i < lines.length; i++) {
        if (lines[i].trim().toLowerCase().startsWith('gpt kb files list')) {
          kbAt = i;
          break;
        }
      }
    }
    int to = lines.length;
    if (kbAt >= 0 && kbAt > from) to = kbAt;
    final int start = from.clamp(0, lines.length);
    final int end = to.clamp(start, lines.length);
    final String body = _sanitize(_stripFence(lines.sublist(start, end).join('\n')));

    return GptHead(
      body: body,
      title: title,
      description: description,
      author: author,
      url: url,
    );
  }

  /// 摘要：脏就用头部描述，再不行用正文首段压平截断；干净的摘要原样返回。
  static String summaryOf(String summary, GptHead head) {
    if (!looksDirtySummary(summary)) return summary;
    final String desc = head.description.trim();
    if (desc.isNotEmpty) return desc;
    return _squash(head.body, 140);
  }

  static final RegExp _imgTag = RegExp(r'<img\b[^>]*>');
  /// 头部里其它没点名的键：`GPT Protected:`、`GPT instructions (English):` 之类。
  static final RegExp _headerKey =
      RegExp(r'^GPT [A-Za-z][A-Za-z0-9 ()&/._-]*:', caseSensitive: false);
  static final RegExp _dimAttr = RegExp(r'''(?:width|height)="\d+px"\s*/?>''');
  static final RegExp _spaces = RegExp(r'\s+');
  /// 正文里还会再抄一遍英文头部，而且这句常常不带冒号：`GPT KB Files List`。
  static final RegExp _kbLine = RegExp(r'^GPT [Kk][Bb] Files List\b', caseSensitive: false);
  /// 裸链接：判断一行是不是「只剩抓取域名」时先把链接掏掉。
  static final RegExp _bareUrl = RegExp(r'https?://[^\s)>\]"]+');
  /// 去掉链接之后仍算「没有正文」的装饰字符。
  static final RegExp _decor = RegExp(r'''[\s\-–—•|·:.,;!?()\[\]<>"`*#_/\\]+''');

  static String _after(String line, String label) => line.substring(label.length).trim();

  /// 剥掉正文外围的 ```markdown / ``` 围栏。有些条目只有开围栏没有收尾，
  /// 所以首尾各看一眼，能剥就剥，剥不到就算了。
  static String _stripFence(String text) {
    final List<String> lines = text.split('\n');
    int a = 0;
    int b = lines.length;
    while (a < b && lines[a].trim().isEmpty) {
      a++;
    }
    while (b > a && lines[b - 1].trim().isEmpty) {
      b--;
    }
    if (a < b && _isFence(lines[a])) a++;
    if (b > a && _isFence(lines[b - 1])) b--;
    while (a < b && lines[a].trim().isEmpty) {
      a++;
    }
    while (b > a && lines[b - 1].trim().isEmpty) {
      b--;
    }
    return lines.sublist(a, b).join('\n');
  }

  static bool _isFence(String line) {
    final String t = line.trim();
    return t.startsWith('```') && t.length <= 16;
  }

  /// 抹掉 HTML 残片与抓取残留行，压缩多余空行。
  static String _sanitize(String text) {
    final List<String> out = <String>[];
    for (final String line in text.split('\n')) {
      if (line.trim().isEmpty) {
        if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
        continue;
      }
      final String bare = line.replaceAll(_imgTag, '').replaceAll(_dimAttr, '');
      final String t = bare.trim();
      // 整行都是标签残片或抓取残留的，直接丢，不留空行。
      if (t.isEmpty || _isJunkLine(t)) continue;
      out.add(bare.trimRight());
    }
    while (out.isNotEmpty && out.last.isEmpty) {
      out.removeLast();
    }
    return out.join('\n');
  }

  /// 正文中间会再贴一遍双语头部：`GPT instructions (English):`、`GPT Title: ...`、
  /// `GPT Description: ...`、`GPT KB Files List`。这些是抓取残渣，剥掉；
  /// 而 `GPT should have empathetic personality ...` 这种真句子必须留着，所以只按
  /// 「已知头部键」判，不按 `GPT ` 前缀一刀切。
  static bool _isJunkLine(String t) {
    final String low = t.toLowerCase();
    if (low.startsWith('gpt ') &&
        (t.endsWith(':') || _headerKey.hasMatch(t) || _kbLine.hasMatch(t))) {
      return true;
    }
    if (t.contains('<img')) return true;
    // 只剩一条抓取链接（`https://files.oaiusercontent.com/…`）的行才丢；
    // 正文里顺带提到的 GPT 链接必须留着，掏掉 URL 后还有字就说明是正文。
    return t.replaceAll(_bareUrl, ' ').replaceAll(_decor, '').isEmpty;
  }

  static String _squash(String body, int max) {
    final String flat = body.replaceAll(_spaces, ' ').trim();
    if (flat.length <= max) return flat;
    return '${flat.substring(0, max).trimRight()}…';
  }
}
