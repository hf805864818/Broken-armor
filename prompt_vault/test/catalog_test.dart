import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show ByteData, CachingAssetBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_vault/data/catalog.dart';
import 'package:prompt_vault/data/models.dart';
import 'package:prompt_vault/data/repository.dart';
import 'package:prompt_vault/data/seed.dart';

/// 内存资源包：把 `assets/corpus/...` 的读盘换成查表，测试不碰真实 bundle。
class _MemBundle extends CachingAssetBundle {
  _MemBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final String? value = files[key];
    if (value == null) throw Exception('missing asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
  }
}

String _manifest(List<Map<String, Object?>> entries) => jsonEncode(<String, Object>{
      'schema': 1,
      'generatedAt': '2026-02-14 06:30',
      'entryCount': entries.length,
      'size': '1.4 MB',
      'entries': entries,
    });

Map<String, Object?> _item(String slug, {String file = ''}) => <String, Object?>{
      'slug': slug,
      'title': 'Claude3.5 Sonnet · 2024-07-12',
      'summary': '系统提示词正文摘要',
      'provider': 'Anthropic',
      'tags': <String>['系统提示词'],
      'sha256': 'a' * 64,
      'updatedAt': '2026-11-10',
      'language': 'en',
      'file': file.isEmpty ? '$slug.md' : file,
    };

void main() {
  test('清单读到条目与正文', () async {
    final bundle = _MemBundle(<String, String>{
      CatalogLoader.manifestPath: _manifest(<Map<String, Object?>>[
        _item('20240712-claude3-5-sonnet'),
        _item('20240304-claude3'),
      ]),
      'assets/corpus/20240712-claude3-5-sonnet.md': 'SYS PROMPT A\n',
      'assets/corpus/20240304-claude3.md': 'SYS PROMPT B\n',
    });

    final CatalogSnapshot? snap = await CatalogLoader.load(bundle);
    expect(snap, isNotNull);
    expect(snap!.entries, hasLength(2));
    expect(snap.generatedAt, '2026-02-14 06:30');
    expect(snap.size, '1.4 MB');
    expect(snap.entries.first.provider, 'Anthropic');
    expect(snap.entries.first.tags, <String>['系统提示词']);
    expect(snap.entries.first.body, 'SYS PROMPT A\n');
  });

  test('正文缺失只跳过那一条', () async {
    final bundle = _MemBundle(<String, String>{
      CatalogLoader.manifestPath: _manifest(<Map<String, Object?>>[
        _item('ok-one'),
        _item('missing-file'),
      ]),
      'assets/corpus/ok-one.md': 'BODY',
    });

    final CatalogSnapshot? snap = await CatalogLoader.load(bundle);
    expect(snap, isNotNull);
    expect(snap!.entries, hasLength(1));
    expect(snap.entries.single.slug, 'ok-one');
  });

  test('清单缺失 / 结构不对返回 null', () async {
    expect(await CatalogLoader.load(_MemBundle(<String, String>{})), isNull);

    final broken = _MemBundle(<String, String>{
      CatalogLoader.manifestPath: '{"schema":1,"entries":"nope"}',
    });
    expect(await CatalogLoader.load(broken), isNull);
  });

  test('refreshCatalog 换上真语料并保留收藏与置顶', () async {
    final PromptRepository repo = PromptRepository();
    final PromptEntry before = repo.entries.first;
    repo.toggleStar(before.slug);
    repo.togglePin(before.slug);
    final bool wantStar = !before.starred;
    final bool wantPin = !before.pinned;

    final bundle = _MemBundle(<String, String>{
      CatalogLoader.manifestPath: _manifest(<Map<String, Object?>>[
        _item(before.slug),
        _item('20240712-claude3-5-sonnet'),
      ]),
      'assets/corpus/${before.slug}.md': 'NEW BODY\n',
      'assets/corpus/20240712-claude3-5-sonnet.md': 'OTHER\n',
    });

    expect(await repo.refreshCatalog(bundle: bundle), isTrue);
    expect(repo.totalEntries, 2);
    expect(repo.lastSync, '2026-02-14 06:30');
    expect(repo.corpusSize, '1.4 MB');

    final PromptEntry carried = repo.entries.firstWhere(
      (PromptEntry e) => e.slug == before.slug,
    );
    expect(carried.starred, wantStar);
    expect(carried.pinned, wantPin);
    expect(carried.body, 'NEW BODY\n');
  });

  test('同步失败时保留 seed 快照不动', () async {
    final PromptRepository repo = PromptRepository();
    final int seeded = repo.totalEntries;
    expect(seeded, seedEntries.length);

    expect(await repo.refreshCatalog(bundle: _MemBundle(<String, String>{})), isFalse);
    expect(repo.totalEntries, seeded);
    expect(repo.corpusSize, kCorpusSize);
  });
}
