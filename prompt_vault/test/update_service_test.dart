import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_vault/core/update/update_models.dart';
import 'package:prompt_vault/core/update/update_service.dart';

void main() {
  group('formatBytes', () {
    test('零与负数返回空串，界面据此隐藏大小', () {
      expect(formatBytes(0), '');
      expect(formatBytes(-1), '');
    });

    test('按 1024 进位并控制小数位', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024), '1.0 KB');
      expect(formatBytes(12345678), '11.8 MB');
      expect(formatBytes(150 * 1024 * 1024), '150 MB');
    });
  });

  group('plainReleaseNotes', () {
    test('去掉反引号，列表符换成中点', () {
      const String raw = '- 自动构建，产物：`*.apk`（安装包）、`*.aab`（商店包）\n'
          '- `*.ipa` 没有 Apple 证书签名，装真机前先自签：';
      expect(
        plainReleaseNotes(raw),
        '· 自动构建，产物：*.apk（安装包）、*.aab（商店包）\n'
        '· *.ipa 没有 Apple 证书签名，装真机前先自签：',
      );
    });

    test('丢掉围栏代码块与表格行，连续空行压成一行', () {
      const String raw =
          '# 标题\n\n\n```\ncode\n```\n| a | b |\n\n正文 **加粗** 结束';
      expect(plainReleaseNotes(raw), '标题\n\n正文 加粗 结束');
    });

    test('空正文返回空串，界面据此隐藏整块', () {
      expect(plainReleaseNotes('   '), '');
      expect(plainReleaseNotes(''), '');
    });
  });

  group('UpdateInfo.tag 解析', () {
    test('splitTag 剥掉 v 前缀并拆出 build', () {
      expect(UpdateInfo.splitTag('v1.3.1+48'), ('1.3.1', 48));
      expect(UpdateInfo.splitTag('1.4.0'), ('1.4.0', 0));
      expect(UpdateInfo.splitTag('v2.0.0+abc'), ('2.0.0', 0));
    });

    test('compareVersions 按数值比较而非字典序', () {
      expect(UpdateInfo.compareVersions('1.10.2', '1.9.9'), greaterThan(0));
      expect(UpdateInfo.compareVersions('1.3.0', '1.3.0'), 0);
      expect(UpdateInfo.compareVersions('1.3', '1.3.0'), 0);
      expect(UpdateInfo.compareVersions('1.2.9', '1.3.0'), lessThan(0));
    });

    test('fromApi 从 release 响应里取 apk / ipa / 说明 / 大小', () {
      final UpdateInfo? info = UpdateInfo.fromApi(<String, dynamic>{
        'tag_name': 'v1.3.1+48',
        'body': '修复若干问题',
        'html_url': 'https://github.com/vbox-Ai/Broken-armor/releases/tag/v1.3.1',
        'assets': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'app-release.apk',
            'browser_download_url': 'https://example.invalid/app-release.apk',
            'size': 12345678,
          },
          <String, dynamic>{
            'name': 'app-release.ipa',
            'browser_download_url': 'https://example.invalid/app-release.ipa',
            'size': 9000000,
          },
        ],
      });

      expect(info, isNotNull);
      expect(info!.version, '1.3.1');
      expect(info.build, 48);
      expect(info.tag, 'v1.3.1+48');
      expect(info.label, '1.3.1 (build 48)');
      expect(info.apkUrl, 'https://example.invalid/app-release.apk');
      expect(info.apkBytes, 12345678);
      expect(info.sizeText, '11.8 MB');
      expect(info.ipaUrl, 'https://example.invalid/app-release.ipa');
      expect(info.notes, '修复若干问题');
      expect(info.releaseUrl, contains('releases/tag/v1.3.1'));
    });

    test('fromApi 缺 tag_name 返回 null；没挂 apk 时 apkUrl 为空串', () {
      expect(UpdateInfo.fromApi(<String, dynamic>{'body': 'x'}), isNull);
      expect(UpdateInfo.fromApi(<String, dynamic>{'tag_name': ''}), isNull);

      final UpdateInfo? bare = UpdateInfo.fromApi(<String, dynamic>{
        'tag_name': 'v1.4.0+1',
      });
      expect(bare, isNotNull);
      expect(bare!.apkUrl, '');
      expect(bare.apkBytes, 0);
      expect(bare.sizeText, '');
      expect(bare.ipaUrl, '');
      expect(bare.notes, '');
    });

    test('isNewerThan 覆盖版本号、build 与旧版三种关系', () {
      const UpdateInfo remote = UpdateInfo(
        version: '1.3.1',
        build: 48,
        tag: 'v1.3.1+48',
        notes: '',
        apkUrl: '',
        apkBytes: 0,
        ipaUrl: '',
        releaseUrl: '',
      );
      expect(remote.isNewerThan('1.3.0', 46), isTrue); // 版本号更高
      expect(remote.isNewerThan('1.3.1', 47), isTrue); // 版本号相同 build 更高
      expect(remote.isNewerThan('1.3.1', 48), isFalse); // 完全相同
      expect(remote.isNewerThan('1.3.1', 50), isFalse); // build 更旧
      expect(remote.isNewerThan('1.4.0', 1), isFalse); // 远端更旧
    });
  });

  group('线路与测速模型', () {
    test('kRoutes 固定 5 条：直连 + 4 个加速前缀', () {
      expect(kRoutes.length, 5);
      expect(kRoutes.first.$1, 'direct');
      expect(kRoutes.first.$3, '');
      expect(kRoutes.skip(1).every((r) => r.$3.startsWith('https://')), isTrue);
    });

    test('RouteProbe.urlFor 直连原样、代理拼前缀', () {
      const RouteProbe direct = RouteProbe(
        key: 'direct',
        label: '直连',
        prefix: '',
        millis: 120,
        bytes: 65536,
      );
      const RouteProbe proxy = RouteProbe(
        key: 'ghfast',
        label: 'ghfast.top',
        prefix: 'https://ghfast.top/',
        millis: 80,
        bytes: 65536,
      );
      const String raw = 'https://github.com/vbox-Ai/Broken-armor/releases/download/v1.3.1/app.apk';
      expect(direct.urlFor(raw), raw);
      expect(proxy.urlFor(raw), 'https://ghfast.top/$raw');
      expect(direct.ok, isTrue);
      expect(direct.latencyText, '120 ms');
      expect(direct.shortLabel, '直连');
      expect(proxy.shortLabel, 'ghfast.top');
    });

    test('RouteProbe.failed 标记超时且不可用', () {
      const RouteProbe bad = RouteProbe.failed(
        key: 'ghproxy',
        label: 'gh-proxy.com',
        prefix: 'https://gh-proxy.com/',
      );
      expect(bad.ok, isFalse);
      expect(bad.millis, -1);
      expect(bad.bytes, 0);
      expect(bad.latencyText, '超时');
    });
  });

  group('DownloadProgress 快照', () {
    test('进行中：比例、大小行与速率行', () {
      const DownloadProgress p = DownloadProgress(
        received: 3355443,
        total: 12345678,
        rate: 1992294,
        label: 'ghfast.top',
      );
      expect(p.failed, isFalse);
      expect(p.done, isFalse);
      expect(p.value, closeTo(0.272, 0.001));
      expect(p.sizeLine, '3.2 MB / 11.8 MB');
      expect(p.rateLine, '1.9 MB/s');
    });

    test('总量未知时 value 为 null，只显示已收字节', () {
      const DownloadProgress p = DownloadProgress(
        received: 1024,
        total: 0,
        rate: 0,
        label: '直连',
      );
      expect(p.value, isNull);
      expect(p.sizeLine, '1.0 KB');
      expect(p.rateLine, '');
    });

    test('failed 构造：error 非空、比例归零', () {
      const DownloadProgress p = DownloadProgress.failed('连接被重置', label: '直连');
      expect(p.failed, isTrue);
      expect(p.error, '连接被重置');
      expect(p.label, '直连');
      expect(p.value, isNull);
      expect(p.done, isFalse);
      expect(p.filePath, '');
    });
  });
}
