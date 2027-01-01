import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../app_version.dart';
import 'update_models.dart';

/// 4 个 GitHub 加速前缀 + 直连（需求 #11 指定这一组）。
/// 顺序即界面默认顺序；真正用哪条由测速结果决定。
const List<(String, String, String)> kRoutes = <(String, String, String)>[
  ('direct', '直连', ''),
  ('ghfast', 'ghfast.top', 'https://ghfast.top/'),
  ('ghproxy', 'gh-proxy.com', 'https://gh-proxy.com/'),
  ('ghproxyorg', 'gh-proxy.org', 'https://gh-proxy.org/'),
  ('ghproxynet', 'ghproxy.net', 'https://ghproxy.net/'),
];

/// 更新链路唯一的 IO 入口：查 latest、并发测速、带进度下载。
///
/// 全程 `dart:io` 直连，不引 http/dio，保证零新增依赖。
class UpdateService {
  UpdateService({this.timeout = const Duration(seconds: 6)});

  /// 单次请求（含响应体）的总超时。
  final Duration timeout;

  /// 单条线路测速预算：超过就当超时，界面显示「超时」。
  static const Duration probeTimeout = Duration(milliseconds: 3500);

  /// 测速只读首 64 KB，够判断连通性与首字节延迟。
  static const int probeWindow = 64 * 1024;

  static const String userAgent = 'prompt-vault-updater/1.0';

  HttpClient _open() => HttpClient()
    ..connectionTimeout = timeout
    ..userAgent = userAgent;

  /// 取 latest release；网络、解析任何一步失败都返回 null（调用方静默）。
  Future<UpdateInfo?> fetchLatest() async {
    final HttpClient client = _open();
    try {
      final HttpClientRequest req =
          await client.getUrl(Uri.parse(kUpdateApiUrl)).timeout(timeout);
      req.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, userAgent);
      final HttpClientResponse resp = await req.close().timeout(timeout);
      if (resp.statusCode != HttpStatus.ok) {
        await resp.drain<void>();
        return null;
      }
      final String body =
          await resp.transform(utf8.decoder).join().timeout(timeout);
      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      return UpdateInfo.fromApi(decoded);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// 5 路并发测速；成功的按时延升序，失败的沉底（按 key 稳定排序）。
  Future<List<RouteProbe>> probeRoutes(String apkUrl) async {
    if (apkUrl.isEmpty) return const <RouteProbe>[];
    final List<RouteProbe> probes = await Future.wait<RouteProbe>(
      <Future<RouteProbe>>[
        for (final (String key, String label, String prefix) in kRoutes)
          _probe(key: key, label: label, prefix: prefix, apkUrl: apkUrl),
      ],
    );
    probes.sort((RouteProbe a, RouteProbe b) {
      if (a.ok != b.ok) return a.ok ? -1 : 1;
      if (!a.ok) return a.key.compareTo(b.key);
      return a.millis.compareTo(b.millis);
    });
    return probes;
  }

  Future<RouteProbe> _probe({
    required String key,
    required String label,
    required String prefix,
    required String apkUrl,
  }) async {
    final String url = prefix.isEmpty ? apkUrl : '$prefix$apkUrl';
    final HttpClient client = _open();
    final Stopwatch watch = Stopwatch()..start();
    try {
      final HttpClientRequest req =
          await client.getUrl(Uri.parse(url)).timeout(probeTimeout);
      req.headers
        ..set(HttpHeaders.userAgentHeader, userAgent)
        ..set(HttpHeaders.rangeHeader, 'bytes=0-${probeWindow - 1}');
      final HttpClientResponse resp = await req.close().timeout(probeTimeout);
      if (resp.statusCode >= HttpStatus.badRequest) {
        await resp.drain<void>();
        return RouteProbe.failed(key: key, label: label, prefix: prefix);
      }
      final int bytes = await _readHead(resp).timeout(probeTimeout);
      watch.stop();
      if (bytes <= 0) {
        return RouteProbe.failed(key: key, label: label, prefix: prefix);
      }
      return RouteProbe(
        key: key,
        label: label,
        prefix: prefix,
        millis: watch.elapsedMilliseconds,
        bytes: bytes,
      );
    } catch (_) {
      return RouteProbe.failed(key: key, label: label, prefix: prefix);
    } finally {
      // 只测首段，剩余响应不留在连接池里
      client.close(force: true);
    }
  }

  /// 读到 cap 或流结束，返回实际字节数。
  Future<int> _readHead(HttpClientResponse resp) async {
    int got = 0;
    await for (final List<int> chunk in resp) {
      got += chunk.length;
      if (got >= probeWindow) break;
    }
    return got;
  }

  /// 边下边报进度，落盘到系统临时目录；成功时最后一张快照带 `filePath`。
  Stream<DownloadProgress> download(UpdateInfo info, RouteProbe route) async* {
    if (info.apkUrl.isEmpty) {
      yield const DownloadProgress.failed('该版本未提供 Android 安装包');
      return;
    }
    final File file = File(_tempPath(info));
    final HttpClient client = _open();
    IOSink? sink;
    try {
      final HttpClientRequest req =
          await client.getUrl(Uri.parse(route.urlFor(info.apkUrl))).timeout(timeout);
      req.headers.set(HttpHeaders.userAgentHeader, userAgent);
      final HttpClientResponse resp = await req.close().timeout(timeout);
      if (resp.statusCode >= HttpStatus.badRequest) {
        await resp.drain<void>();
        yield DownloadProgress.failed('HTTP ${resp.statusCode}', label: route.shortLabel);
        return;
      }
      final int total =
          resp.contentLength > 0 ? resp.contentLength : info.apkBytes;
      sink = file.openWrite();
      int received = 0;
      int lastEmit = 0;
      final Stopwatch watch = Stopwatch()..start();
      await for (final List<int> chunk in resp) {
        sink.add(chunk);
        received += chunk.length;
        final int ms = watch.elapsedMilliseconds;
        if (ms - lastEmit >= 140) {
          lastEmit = ms;
          yield DownloadProgress(
            received: received,
            total: total,
            rate: _rate(received, ms),
            label: route.shortLabel,
          );
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      yield DownloadProgress(
        received: received,
        total: total,
        rate: _rate(received, watch.elapsedMilliseconds),
        label: route.shortLabel,
        filePath: file.path,
        done: true,
      );
    } catch (error) {
      yield DownloadProgress.failed('下载中断：$error', label: route.shortLabel);
    } finally {
      final IOSink? pending = sink;
      if (pending != null) {
        try {
          await pending.close();
        } catch (_) {
          // 半截文件留着也无害，下次同路径直接覆盖
        }
      }
      client.close(force: true);
    }
  }

  static int _rate(int bytes, int millis) {
    if (millis <= 0) return 0;
    return (bytes * 1000 / millis).round();
  }

  /// 同版本反复下载复用同一路径，避免临时目录堆垃圾。
  static String _tempPath(UpdateInfo info) {
    final String name = 'prompt-vault-${info.version}+${info.build}.apk';
    return '${Directory.systemTemp.path}${Platform.pathSeparator}$name';
  }
}
