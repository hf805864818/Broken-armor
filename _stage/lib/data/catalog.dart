import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'models.dart';

/// 语料清单快照：`assets/corpus/manifest.json` 的元数据 + 每条的正文。
///
/// 清单由 `tools/sync_prompts.py` 定时生成（CI 见 `.github/workflows/sync-corpus.yml`），
/// 正文仍是独立的 `.md` 文件 —— 清单只放元数据，正文按需逐条读，
/// 这样首屏不必解析一个 1.4 MB 的 JSON。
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

  /// 读清单 + 逐条正文。单条缺失只跳过该条，清单整体缺失返回 `null`。
  static Future<CatalogSnapshot?> load(AssetBundle bundle) async {
    try {
      final String raw = await bundle.loadString(manifestPath);
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final Object? list = decoded['entries'];
      if (list is! List) return null;

      final entries = <PromptEntry>[];
      for (final Object? item in list) {
        if (item is! Map<String, dynamic>) continue;
        final String file = _str(item['file']);
        if (file.isEmpty) continue;

        final String body;
        try {
          body = await bundle.loadString('$_dir/$file');
        } catch (_) {
          continue; // 正文缺失不算致命：其余条目照收
        }
        if (body.isEmpty) continue;

        final String slug = _str(item['slug']);
        entries.add(
          PromptEntry(
            slug: slug.isEmpty ? _stemOf(file) : slug,
            title: _str(item['title']),
            summary: _str(item['summary']),
            provider: _str(item['provider']),
            tags: _strings(item['tags']),
            sha256: _str(item['sha256']),
            updatedAt: _str(item['updatedAt']),
            body: body,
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
