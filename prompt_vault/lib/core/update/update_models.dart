/// 更新链路的纯数据层（需求 #11）：release 元数据、线路测速结果、下载快照。
/// 不含 IO，单测直接构造即可。
library;

/// `12345678` → `11.8 MB`；0 或负数返回空串，界面据此隐藏大小。
String formatBytes(int bytes) {
  if (bytes <= 0) return '';
  const List<String> units = <String>['B', 'KB', 'MB', 'GB'];
  double value = bytes.toDouble();
  int index = 0;
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024;
    index++;
  }
  final bool whole = index == 0 || value >= 100;
  return '${value.toStringAsFixed(whole ? 0 : 1)} ${units[index]}';
}

/// GitHub release 正文（Markdown）→ 弹窗「更新说明」里能直接读的纯文本。
///
/// 只解决弹窗里真的会露出来的几种记号：围栏代码块、行内反引号、`**` 粗体、
/// 标题 `#`、行首 `-`/`*`/`1.` 列表符，以及 markdown 反斜杠转义。
/// 连续空行压成一行；表格行直接丢弃。不做完整 Markdown 解析，也不生成富文本。
String plainReleaseNotes(String raw) {
  if (raw.trim().isEmpty) return '';
  final StringBuffer out = StringBuffer();
  bool lastBlank = true;
  bool inFence = false;
  for (final String rawLine in raw.replaceAll('\r\n', '\n').split('\n')) {
    final String line = rawLine.trim();
    if (line.startsWith('```') || line.startsWith('~~~')) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    if (line.startsWith('|')) continue;
    String body = line;
    body = body.replaceFirst(RegExp(r'^#{1,6}\s*'), '');
    body = body.replaceFirst(RegExp(r'^[-*+]\s+'), '· ');
    body = body.replaceFirst(RegExp(r'^\d+[.)]\s+'), '· ');
    body = body.replaceAllMapped(
      RegExp(r'\\([\\`*_{}\[\]()#+\-.!])'),
      (Match m) => m.group(1) ?? '',
    );
    body = body.replaceAll('**', '').replaceAll('`', '');
    if (body.trim().isEmpty) {
      if (lastBlank) continue;
      lastBlank = true;
      out.writeln();
      continue;
    }
    lastBlank = false;
    out.writeln(body);
  }
  return out.toString().trim();
}

/// GitHub 一个 release 里我们关心的字段。
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.tag,
    required this.notes,
    required this.apkUrl,
    required this.apkBytes,
    required this.ipaUrl,
    required this.releaseUrl,
  });

  /// 语义化版本，形如 `1.3.1`。
  final String version;

  /// build 号，来自 tag 的 `+N`。
  final int build;

  /// 原样 tag，形如 `v1.3.1+48`。
  final String tag;

  /// release 正文（Markdown），可能为空。
  final String notes;

  /// Android 直装包地址；该 release 没挂 apk 时为空串。
  final String apkUrl;

  /// 安装包字节数，来自 API 的 `assets[].size`；未知为 0。
  final int apkBytes;

  /// iOS 未签名包地址；没有则空串。
  final String ipaUrl;

  /// release 网页地址，作为兜底落地页。
  final String releaseUrl;

  /// `1.3.1 (build 48)`
  String get label => '$version (build $build)';

  /// `11.8 MB`，未知返回空串。
  String get sizeText => formatBytes(apkBytes);

  /// 远端是否比本地新：先比三段版本号，再比 build。
  bool isNewerThan(String localVersion, int localBuild) {
    final int cmp = compareVersions(version, localVersion);
    if (cmp != 0) return cmp > 0;
    return build > localBuild;
  }

  /// `v1.3.1+48` → `('1.3.1', 48)`；没有 `+N` 时 build 记 0。
  static (String, int) splitTag(String raw) {
    final String body =
        raw.startsWith('v') || raw.startsWith('V') ? raw.substring(1) : raw;
    final int plus = body.indexOf('+');
    if (plus < 0) return (body.trim(), 0);
    final int build = int.tryParse(body.substring(plus + 1).trim()) ?? 0;
    return (body.substring(0, plus).trim(), build);
  }

  /// 按 `1.10.2` > `1.9.9` 比较；段数不同时短的补 0。
  static int compareVersions(String a, String b) {
    final List<int> pa = _segments(a);
    final List<int> pb = _segments(b);
    final int len = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < len; i++) {
      final int x = i < pa.length ? pa[i] : 0;
      final int y = i < pb.length ? pb[i] : 0;
      if (x != y) return x < y ? -1 : 1;
    }
    return 0;
  }

  static List<int> _segments(String version) {
    return <int>[
      for (final String seg in version.split('.'))
        int.tryParse(seg.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
    ];
  }

  /// 解析 API 响应；缺 `tag_name` 视为无效返回 null。
  static UpdateInfo? fromApi(Map<String, dynamic> json) {
    final Object? tagRaw = json['tag_name'];
    if (tagRaw is! String || tagRaw.isEmpty) return null;
    final (String version, int build) = splitTag(tagRaw);
    if (version.isEmpty) return null;

    String apk = '';
    int apkBytes = 0;
    String ipa = '';
    final Object? assets = json['assets'];
    if (assets is List) {
      for (final Object? item in assets) {
        if (item is! Map<String, dynamic>) continue;
        final Object? name = item['name'];
        final Object? url = item['browser_download_url'];
        if (name is! String || url is! String) continue;
        final String lower = name.toLowerCase();
        if (lower.endsWith('.apk') && apk.isEmpty) {
          apk = url;
          final Object? size = item['size'];
          apkBytes = size is int ? size : 0;
        } else if (lower.endsWith('.ipa') && ipa.isEmpty) {
          ipa = url;
        }
      }
    }

    final Object? body = json['body'];
    final Object? page = json['html_url'];
    return UpdateInfo(
      version: version,
      build: build,
      tag: tagRaw,
      notes: body is String ? body : '',
      apkUrl: apk,
      apkBytes: apkBytes,
      ipaUrl: ipa,
      releaseUrl: page is String ? page : '',
    );
  }
}

/// 一条线路的一次测速：`prefix` 为空即直连。
class RouteProbe {
  const RouteProbe({
    required this.key,
    required this.label,
    required this.prefix,
    required this.millis,
    required this.bytes,
  });

  /// 失败线路：`millis = -1`，界面显示「超时」。
  const RouteProbe.failed({
    required this.key,
    required this.label,
    required this.prefix,
  })  : millis = -1,
        bytes = 0;

  /// 稳定标识，`direct` / `ghfast` 等。
  final String key;

  /// 展示名，`直连` / `ghfast.top`。
  final String label;

  /// 加速前缀；直连为空串。
  final String prefix;

  /// 首字节耗时（毫秒），-1 表示失败。
  final int millis;

  /// 本次测速实际读到的字节数。
  final int bytes;

  bool get ok => millis >= 0;

  String get latencyText => ok ? '$millis ms' : '超时';

  /// 把原始 asset 地址套上本条线路。
  String urlFor(String raw) => prefix.isEmpty ? raw : '$prefix$raw';

  /// 直连记 `直连`，代理记域名，用于「本次使用」标签。
  String get shortLabel {
    if (prefix.isEmpty) return '直连';
    final Uri? uri = Uri.tryParse(prefix);
    final String host = uri?.host ?? '';
    return host.isEmpty ? label : host;
  }
}

/// 下载中的一张快照：`error` 非空即失败，`done` 为真表示已落盘。
class DownloadProgress {
  const DownloadProgress({
    required this.received,
    required this.total,
    required this.rate,
    required this.label,
    this.filePath = '',
    this.done = false,
    this.error = '',
  });

  const DownloadProgress.failed(String message, {this.label = ''})
      : received = 0,
        total = 0,
        rate = 0,
        filePath = '',
        done = false,
        error = message;

  /// 已接收字节。
  final int received;

  /// 总字节；服务端没给 Content-Length 时为 0。
  final int total;

  /// 瞬时速率（字节/秒）。
  final int rate;

  /// 当前线路展示名。
  final String label;

  /// 落盘后的绝对路径，只有 `done` 为真才有值。
  final String filePath;

  final bool done;
  final String error;

  bool get failed => error.isNotEmpty;

  /// 进度比例；总量未知返回 null，界面走不确定态。
  double? get value => total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : null;

  /// `3.2 MB / 11.8 MB`
  String get sizeLine {
    final String got = formatBytes(received);
    if (total <= 0) return got;
    return '$got / ${formatBytes(total)}';
  }

  /// `1.9 MB/s`
  String get rateLine => rate > 0 ? '${formatBytes(rate)}/s' : '';
}
