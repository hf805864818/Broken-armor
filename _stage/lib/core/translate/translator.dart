import 'dart:convert';
import 'dart:io'
    show
        ContentType,
        HttpClient,
        HttpClientRequest,
        HttpClientResponse,
        HttpHeaders,
        HttpStatus;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:shared_preferences/shared_preferences.dart';

/// 一档翻译目标语言。
///
/// [code] 与 `locale_controller.dart` 的界面语言 tag 对齐（同一套用户认知），
/// [google] / [myMemory] 是两家服务各自的方言：Google 用 `zh-CN`，
/// MyMemory 认 `zh-CN` 但源语言必须给死，不能 `auto`。
class TranslateLang {
  const TranslateLang({
    required this.code,
    required this.autonym,
    required this.english,
    required this.google,
    required this.myMemory,
  });

  /// 稳定标识，落盘用。
  final String code;

  /// 母语写法（列表主标题）。
  final String autonym;

  /// 英文名（列表副标题）。
  final String english;

  /// Google 翻译的 `tl`。
  final String google;

  /// MyMemory 的 `langpair` 目标端。
  final String myMemory;
}

/// 12 档目标语言：与设置页界面语言的 11 档同序，末尾多一档葡语。
const List<TranslateLang> kTranslateLangs = <TranslateLang>[
  TranslateLang(
    code: 'zh-Hans',
    autonym: '简体中文',
    english: 'Chinese (Simplified)',
    google: 'zh-CN',
    myMemory: 'zh-CN',
  ),
  TranslateLang(
    code: 'zh-Hant',
    autonym: '繁體中文',
    english: 'Chinese (Traditional)',
    google: 'zh-TW',
    myMemory: 'zh-TW',
  ),
  TranslateLang(
    code: 'en',
    autonym: 'English',
    english: 'English',
    google: 'en',
    myMemory: 'en',
  ),
  TranslateLang(
    code: 'ja',
    autonym: '日本語',
    english: 'Japanese',
    google: 'ja',
    myMemory: 'ja',
  ),
  TranslateLang(
    code: 'ko',
    autonym: '한국어',
    english: 'Korean',
    google: 'ko',
    myMemory: 'ko',
  ),
  TranslateLang(
    code: 'es',
    autonym: 'Español',
    english: 'Spanish',
    google: 'es',
    myMemory: 'es',
  ),
  TranslateLang(
    code: 'fr',
    autonym: 'Français',
    english: 'French',
    google: 'fr',
    myMemory: 'fr',
  ),
  TranslateLang(
    code: 'de',
    autonym: 'Deutsch',
    english: 'German',
    google: 'de',
    myMemory: 'de',
  ),
  TranslateLang(
    code: 'ru',
    autonym: 'Русский',
    english: 'Russian',
    google: 'ru',
    myMemory: 'ru',
  ),
  TranslateLang(
    code: 'ar',
    autonym: 'العربية',
    english: 'Arabic',
    google: 'ar',
    myMemory: 'ar',
  ),
  TranslateLang(
    code: 'id',
    autonym: 'Bahasa Indonesia',
    english: 'Indonesian',
    google: 'id',
    myMemory: 'id',
  ),
  TranslateLang(
    code: 'pt',
    autonym: 'Português',
    english: 'Portuguese',
    google: 'pt',
    myMemory: 'pt',
  ),
];

/// tag → 语言；未知 tag 回落第一档（简体中文）。
TranslateLang translateLangOf(String? code) {
  for (final TranslateLang lang in kTranslateLangs) {
    if (lang.code == code) return lang;
  }
  return kTranslateLangs.first;
}

/// 翻译链路的失败：两家服务都不可用时抛出去，调用方负责回到原文。
class TranslationException implements Exception {
  const TranslationException(this.message);

  final String message;

  @override
  String toString() => 'TranslationException: $message';
}

/// HTTP 发送器签名：`form == null` 表示 GET，否则 POST urlencoded（测试注入点）。
typedef TranslatorSend = Future<String> Function(
  Uri uri,
  Map<String, String>? form,
);

/// Markdown 正文翻译器。
///
/// 结构保证：
/// * ```` ``` ```` 围栏代码块**原样保留**，一个字都不发出去；
/// * `#` / `-` / `*` / `1.` / `>` 前缀与行首缩进在译文里补回；
/// * 段内换行尽量保住，服务端合并/拆行时退回逐行翻，宁可多几个请求
///   也不让 markdown 结构散架。
///
/// 主路 Google `translate_a/single`（`client=gtx`，免费无 key），
/// 失败回落 MyMemory（单请求 500 字节上限，内部按行切片）。
class Translator {
  Translator({TranslatorSend? send}) : _send = send ?? _post;

  final TranslatorSend _send;

  /// 单次请求的连接 + 读取上限。
  static const Duration hopTimeout = Duration(seconds: 5);

  /// 单请求正文字符上限（Google GET 上限约 2k URL，POST 宽松，取保守值）。
  static const int maxChunk = 1200;

  /// MyMemory 的免费额度按字节算，留 80 字节给 query 编码膨胀。
  static const int maxBytes = 420;

  /// 内存缓存上限：一篇长正文约 20–40 段，240 条够放五篇。
  static const int maxCacheEntries = 240;

  static const String _googleEndpoint =
      'https://translate.googleapis.com/translate_a/single';
  static const String _myMemoryEndpoint =
      'https://api.mymemory.translated.net/get';
  static const String _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/122.0 Safari/537.36';

  final Map<String, String> _cache = <String, String>{};

  /// Google 连续失败次数：本机（国内网络）常常整条不可达，
  /// 攒到 2 次就这一段直接走 MyMemory，别每段都等满超时。
  int _googleFails = 0;

  /// 熔断期间跳过的段数：每满 [_probeEvery] 段仍探一次 Google，
  /// 网络换了（挂上梯子、换 Wi-Fi）能自己恢复，不必重启 App。
  int _googleSkipped = 0;

  static const int _probeEvery = 25;

  static final RegExp _fenceRe = RegExp(r'```[\s\S]*?```');
  static final RegExp _prefixRe =
      RegExp(r'^[ \t]*(?:(?:#{1,6}|>|[-*+]|\d+[.)])[ \t]+)*');
  static final RegExp _letterRe = RegExp(
    '[A-Za-z\u00C0-\u024F\u0370-\u04FF\u0590-\u06FF\u0900-\u097F'
    '\u3040-\u30FF\u4E00-\u9FFF\uAC00-\uD7AF]',
  );
  static final RegExp _cjkRe = RegExp('[\u4E00-\u9FFF]');

  /// 缓存导出（给 `shared_preferences` 落盘）；空缓存返回 null。
  String? get cacheJson => _cache.isEmpty ? null : jsonEncode(_cache);

  /// 读回上一次会话的缓存；坏 JSON 静默丢弃。
  void loadCache(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final MapEntry<Object?, Object?> e in decoded.entries) {
        final Object? k = e.key;
        final Object? v = e.value;
        if (k is String && v is String) _cache[k] = v;
      }
    } catch (_) {
      _cache.clear();
    }
  }

  void clearCache() => _cache.clear();

  /// 翻译整篇正文（含 markdown）。
  Future<String> markdown(String text, TranslateLang target) async {
    if (text.trim().isEmpty) return text;
    final StringBuffer out = StringBuffer();
    int cursor = 0;
    for (final RegExpMatch m in _fenceRe.allMatches(text)) {
      if (m.start > cursor) {
        out.write(await _prose(text.substring(cursor, m.start), target));
      }
      out.write(m.group(0));
      cursor = m.end;
    }
    if (cursor < text.length) {
      out.write(await _prose(text.substring(cursor), target));
    }
    return out.toString();
  }

  /// 围栏之外的一段 markdown：逐行判定，连续普通行合并成一次请求。
  Future<String> _prose(String block, TranslateLang target) async {
    final List<String> lines = block.split('\n');
    final List<String> out = <String>[];
    final List<String> buf = <String>[];

    Future<void> flush() async {
      if (buf.isEmpty) return;
      final String dst = await _unit(buf.join('\n'), target);
      final List<String> got = dst.split('\n');
      if (got.length == buf.length) {
        for (int i = 0; i < buf.length; i++) {
          out.add(_withPrefix(buf[i], got[i]));
        }
      } else if (buf.length == 1) {
        out.add(_withPrefix(buf.single, dst));
      } else {
        // 服务端把行合并了：退回逐行，保住列表与段落边界。
        for (final String line in buf) {
          out.add(_withPrefix(line, await _unit(line, target)));
        }
      }
      buf.clear();
    }

    for (final String line in lines) {
      if (line.trim().isEmpty) {
        await flush();
        out.add(line);
        continue;
      }
      final String prefix = _prefixOf(line);
      if (prefix.isNotEmpty) {
        await flush();
        out.add(prefix + await _unit(line.substring(prefix.length), target));
        continue;
      }
      buf.add(line);
      if (buf.join('\n').length >= maxChunk) await flush();
    }
    await flush();
    return out.join('\n');
  }

  /// 翻译一个最小单元（无围栏、无跨行结构），带缓存与两级回落。
  Future<String> _unit(String src, TranslateLang target) async {
    final String text = src.trim();
    if (text.isEmpty || !_letterRe.hasMatch(text)) return src;
    final String key = '${target.code}\u0000$text';
    final String? hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // 命中即续命：最近用过的排到队尾
      return hit;
    }
    String result;
    bool tryGoogle = _googleFails < 2;
    if (!tryGoogle) {
      // 熔断中：跳过，但攒够 _probeEvery 段探一次，给恢复留个口子。
      tryGoogle = ++_googleSkipped >= _probeEvery;
      if (tryGoogle) _googleSkipped = 0;
    }
    if (!tryGoogle) {
      result = await _viaMyMemory(text, target);
    } else {
      try {
        result = await _viaGoogle(text, target);
        _googleFails = 0;
        _googleSkipped = 0;
      } catch (_) {
        _googleFails++;
        result = await _viaMyMemory(text, target);
      }
    }
    _cache[key] = result;
    while (_cache.length > maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    return result;
  }

  Future<String> _viaGoogle(String text, TranslateLang target) async {
    final StringBuffer sb = StringBuffer();
    for (final String piece in _charChunks(text, maxChunk)) {
      final String core = piece.trimRight();
      if (core.isEmpty) {
        sb.write(piece);
        continue;
      }
      final String body = await _send(
        Uri.parse(_googleEndpoint),
        <String, String>{
          'client': 'gtx',
          'sl': 'auto',
          'tl': target.google,
          'dt': 't',
          'q': core,
        },
      );
      sb.write(parseGoogle(body));
      sb.write(piece.substring(core.length));
    }
    return sb.toString();
  }

  Future<String> _viaMyMemory(String text, TranslateLang target) async {
    final String source = _cjkRe.hasMatch(text) ? 'zh-CN' : 'en';
    final StringBuffer sb = StringBuffer();
    for (final String piece in _byteChunks(text, maxBytes)) {
      final String core = piece.trimRight();
      if (core.trim().isEmpty) {
        sb.write(piece);
        continue;
      }
      final Uri uri =
          Uri.parse(_myMemoryEndpoint).replace(queryParameters: <String, String>{
        'q': core,
        'langpair': '$source|${target.myMemory}',
      });
      final String body = await _send(uri, null);
      sb.write(parseMyMemory(body));
      sb.write(piece.substring(core.length));
    }
    return sb.toString();
  }

  /// `[[["译文","原文",…],…],…]` → 拼接所有分段。
  static String parseGoogle(String body) {
    final Object? data = _decode(body, '译文结构不符');
    if (data is! List || data.isEmpty) {
      throw const TranslationException('译文结构不符');
    }
    final Object? segments = data.first;
    if (segments is! List) throw const TranslationException('译文结构不符');
    final StringBuffer out = StringBuffer();
    for (final Object? seg in segments) {
      if (seg is List && seg.isNotEmpty && seg.first is String) {
        out.write(seg.first as String);
      }
    }
    final String text = out.toString().trim();
    if (text.isEmpty) throw const TranslationException('译文为空');
    return text;
  }

  /// `{"responseData":{"translatedText":…},"responseStatus":200}`
  static String parseMyMemory(String body) {
    final Object? data = _decode(body, '回退译文结构不符');
    if (data is! Map) throw const TranslationException('回退译文结构不符');
    final Object? status = data['responseStatus'];
    if (status is num && status != 200) {
      throw TranslationException('回退服务状态 $status');
    }
    final Object? payload = data['responseData'];
    if (payload is! Map) throw const TranslationException('回退译文结构不符');
    final Object? text = payload['translatedText'];
    if (text is! String) throw const TranslationException('回退译文缺失');
    final String out = text.trim();
    if (out.isEmpty) throw const TranslationException('回退译文为空');
    if (out.toUpperCase().contains('MYMEMORY WARNING')) {
      throw const TranslationException('回退额度用尽');
    }
    return out;
  }

  /// JSON 解析失败统一折成 [TranslationException]：调用方只认这一种。
  static Object? _decode(String body, String message) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw TranslationException(message);
    }
  }

  /// 行首 markdown 前缀（含缩进）。普通行返回空串。
  static String _prefixOf(String line) {
    final RegExpMatch? m = _prefixRe.firstMatch(line);
    return m == null ? '' : m.group(0)!;
  }

  /// 把 [source] 的前缀补到 [translated] 上，服务端已保留时不重复加。
  static String _withPrefix(String source, String translated) {
    final String prefix = _prefixOf(source);
    final String core = translated.trim();
    if (prefix.isEmpty) return core;
    final String marker = prefix.trim();
    if (marker.isEmpty) return prefix + core;
    final String body =
        core.startsWith(marker) ? core.substring(marker.length).trimLeft() : core;
    return prefix + body;
  }

  /// 按字符数切片，切口优先落在换行，其次标点；拼回即原文（含分隔符）。
  static List<String> _charChunks(String text, int limit) {
    if (text.length <= limit) return <String>[text];
    final List<String> out = <String>[];
    int start = 0;
    while (start < text.length) {
      final int end = start + limit;
      if (end >= text.length) {
        out.add(text.substring(start));
        break;
      }
      final int cut = _cutAt(text, start, end);
      out.add(text.substring(start, cut));
      start = cut;
    }
    return out;
  }

  static int _cutAt(String text, int start, int end) {
    final int floor = start + ((end - start) ~/ 2);
    for (int i = end; i > floor; i--) {
      if (text[i - 1] == '\n') return i;
    }
    for (int i = end; i > floor; i--) {
      if ('。！？；.!?;'.contains(text[i - 1])) return i;
    }
    return end;
  }

  /// 按 UTF-8 字节切片（MyMemory 的硬限制），切口优先落在换行。
  static List<String> _byteChunks(String text, int limit) {
    final List<String> out = <String>[];
    final StringBuffer cur = StringBuffer();
    int bytes = 0;

    void flush() {
      if (cur.isEmpty) return;
      out.add(cur.toString());
      cur.clear();
      bytes = 0;
    }

    for (final String line in text.split('\n')) {
      final String piece = '$line\n';
      final int len = utf8.encode(piece).length;
      if (bytes + len <= limit) {
        cur.write(piece);
        bytes += len;
        continue;
      }
      flush();
      if (len <= limit) {
        cur.write(piece);
        bytes = len;
        continue;
      }
      // 单行就超限：按最坏 4 字节/字符硬切。
      final int step = (limit ~/ 4).clamp(1, limit);
      for (int start = 0; start < line.length; start += step) {
        final int end = start + step < line.length ? start + step : line.length;
        cur.write(line.substring(start, end));
        if (end < line.length) flush();
      }
      cur.write('\n');
      bytes = 1;
    }
    flush();
    return out;
  }

  static Future<String> _post(Uri uri, Map<String, String>? form) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = hopTimeout
      ..userAgent = _userAgent;
    try {
      final HttpClientRequest request = form == null
          ? await client.getUrl(uri).timeout(hopTimeout)
          : await client.postUrl(uri).timeout(hopTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (form != null) {
        request.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
          charset: 'utf-8',
        );
        request.add(utf8.encode(Uri(queryParameters: form).query));
      }
      final HttpClientResponse response =
          await request.close().timeout(hopTimeout);
      if (response.statusCode != HttpStatus.ok) {
        throw TranslationException('HTTP ${response.statusCode}');
      }
      return await response.transform(utf8.decoder).join().timeout(hopTimeout);
    } finally {
      client.close(force: true);
    }
  }
}

/// 翻译语言选择 + 翻译执行（单例，照 `Haptics` 的写法）。
///
/// 用单例而不是 InheritedWidget：详情页顶栏、变量回填后的重译、
/// 设置页读数三处都要它，挂作用域会逼着每个测试 harness 也挂一层；
/// 没有 prefs 时退化成纯内存（选语言不落盘，翻译照常）。
class TranslationController extends ChangeNotifier {
  TranslationController() : _translator = Translator();

  /// 注入发送器的测试构造：不碰真网。
  TranslationController.withTranslator(Translator translator)
      : _translator = translator;

  static final TranslationController instance = TranslationController();

  static const String prefsLang = 'prompt_vault.translate.lang';
  static const String prefsCache = 'prompt_vault.translate.cache';

  final Translator _translator;
  TranslateLang _lang = kTranslateLangs.first;
  SharedPreferences? _prefs;

  TranslateLang get lang => _lang;

  String get langCode => _lang.code;

  String get autonym => _lang.autonym;

  /// 挂载落盘：读回目标语言与译文缓存。`null` 表示不落盘（测试）。
  Future<void> bind(SharedPreferences? prefs) async {
    _prefs = prefs;
    if (prefs == null) return;
    _lang = translateLangOf(prefs.getString(prefsLang));
    _translator.loadCache(prefs.getString(prefsCache));
    notifyListeners();
  }

  /// 换目标语言：立即生效并落盘，不等下一次翻译。
  Future<void> select(TranslateLang value) async {
    if (value.code == _lang.code) return;
    _lang = value;
    await _prefs?.setString(prefsLang, value.code);
    notifyListeners();
  }

  /// 翻一篇正文；失败向上抛 [TranslationException]，调用方保留原文。
  Future<String> translate(String markdown) async {
    final String out = await _translator.markdown(markdown, _lang);
    final String? cache = _translator.cacheJson;
    if (cache != null) await _prefs?.setString(prefsCache, cache);
    return out;
  }

  /// 清空译文缓存（设置页「清除缓存」复用）。
  Future<void> clearCache() async {
    _translator.clearCache();
    await _prefs?.remove(prefsCache);
  }
}
