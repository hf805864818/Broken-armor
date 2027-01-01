import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../core/util/corpus_clean.dart';
import 'models.dart';

/// 语料清单快照：`assets/corpus/manifest.json` 的元数据 + 每条的正文。
///
/// 清单由 `tools/sync_prompts.py` 定时生成（CI 见 `.github/workflows/sync-corpus.yml`），
/// 正文仍是独立的 `.md` 文件：清单只放元数据，正文一次性并发读入内存
/// （全文检索要求正文常驻内存，见 repository.dart 的检索实现）。
class CatalogSnapshot {
  const CatalogSnapshot({
    required this.generatedAt,
    required this.size,
    required this.entries,
  });

  /// 清单生成时间，形如 `2026-02-14 06:30`（UTC+8）。
  final String generatedAt;

  /// 语料体量的人类可读值，形如 `1.4 MB`。
  final String size;

  final List<PromptEntry> entries;
}

/// 清单读取器。任何异常都收敛成 `null`：调用方回落到 `seed.dart` 快照。
abstract final class CatalogLoader {
  /// 清单路径（`pubspec.yaml` 里已声明整个 `assets/corpus/` 目录）。
  static const String manifestPath = 'assets/corpus/manifest.json';

  static const String _dir = 'assets/corpus';

  /// 每批并发读取的正文条数。
  ///
  /// 上游目录已同步到 1800+ 条 / 9 MB 量级，逐条 `await` 会串起同数量的
  /// asset round-trip，首屏凭空多等半秒以上；分批并发把这部分压到十几批。
  /// 批不宜太大：移动端同时持有过多待解码字节会让内存峰值变难看。
  static const int _batchSize = 64;

  /// 读清单 + 正文。单条缺失只跳过该条，清单整体缺失返回 `null`。
  static Future<CatalogSnapshot?> load(AssetBundle bundle) async {
    try {
      final String raw = await bundle.loadString(manifestPath);
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final Object? list = decoded['entries'];
      if (list is! List) return null;

      final items = <Map<String, dynamic>>[];
      final files = <String>[];
      for (final Object? item in list) {
        if (item is! Map<String, dynamic>) continue;
        final String file = _str(item['file']);
        if (file.isEmpty) continue;
        items.add(item);
        files.add(file);
      }
      if (files.isEmpty) return null;

      final List<String> bodies = await _readAll(bundle, files);

      final entries = <PromptEntry>[];
      for (int i = 0; i < files.length; i++) {
        final String body = bodies[i];
        if (body.isEmpty) continue; // 正文缺失不算致命：其余条目照收
        final Map<String, dynamic> item = items[i];
        final String file = files[i];
        final String slug = _str(item['slug']);
        // 抓取语料自带一层导出头部，正文与摘要都要先洗一遍。
        final GptHead head = CorpusClean.parse(body);
        final String rawTitle = _str(item['title']);
        final String cleanBody = head.body.isEmpty ? body : head.body;
        entries.add(
          PromptEntry(
            slug: slug.isEmpty ? _stemOf(file) : slug,
            title: head.title.isEmpty ? rawTitle : head.title,
            summary: CorpusClean.summaryOf(_str(item['summary']), head),
            provider: _str(item['provider']),
            tags: _strings(item['tags']),
            sha256: _str(item['sha256']),
            updatedAt: _str(item['updatedAt']),
            body: cleanBody,
            language: _str(item['language']).isEmpty ? 'en' : _str(item['language']),
          ),
        );
      }
      if (entries.isEmpty) return null;

      return CatalogSnapshot(
        generatedAt: _str(decoded['generatedAt']),
        size: _str(decoded['size']),
        entries: entries,
      );
    } catch (_) {
      return null;
    }
  }

  /// 按 `_batchSize` 分批并发读正文，返回与 `files` 等长、同序的正文列表。
  static Future<List<String>> _readAll(
    AssetBundle bundle,
    List<String> files,
  ) async {
    final out = List<String>.filled(files.length, '');
    for (int start = 0; start < files.length; start += _batchSize) {
      int end = start + _batchSize;
      if (end > files.length) end = files.length;
      final List<String> batch = await Future.wait(<Future<String>>[
        for (int i = start; i < end; i++) _readBody(bundle, files[i]),
      ]);
      for (int k = 0; k < batch.length; k++) {
        out[start + k] = batch[k];
      }
    }
    return out;
  }

  /// 单条正文；缺失或读失败一律当空串，由调用方跳过该条。
  static Future<String> _readBody(AssetBundle bundle, String file) async {
    try {
      return await bundle.loadString('$_dir/$file');
    } catch (_) {
      return '';
    }
  }

  static String _str(Object? value) => value is String ? value : '';

  static List<String> _strings(Object? value) {
    if (value is! List) return const <String>[];
    return value.whereType<String>().toList(growable: false);
  }

  static String _stemOf(String file) {
    final int dot = file.lastIndexOf('.');
    return dot <= 0 ? file : file.substring(0, dot);
  }
}
