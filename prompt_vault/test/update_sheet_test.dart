// 更新弹层的版面回归测试。
//
// 背景：`AppType.*` 的第一个参数是设计缩放比 `s`，字号写在方法内部；
// 早先这里把它当成「style(字号, 颜色)」用，传了 `19 * s` 进去，
// 实际字号被再乘一次内建字号，放大到两百多号，弹窗只能看见一个巨大的数字加豆腐块。
// 这组用例就是拿字体大小当护栏，防止同样的用法再溜进来。

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:prompt_vault/core/app_version.dart';
import 'package:prompt_vault/core/theme/app_theme.dart';
import 'package:prompt_vault/core/theme/typography.dart';
import 'package:prompt_vault/core/update/update_models.dart';
import 'package:prompt_vault/features/update/update_sheet.dart';

const UpdateInfo _info = UpdateInfo(
  version: '1.4.0',
  build: 53,
  tag: 'v1.4.0+53',
  notes: '# 本次更新\n\n'
      '- 修复弹窗字号被放大\n'
      '- 产物 `*.apk` 直装，`*.ipa` 需自签',
  apkUrl: 'https://example.com/prompt-vault-1.4.0.apk',
  apkBytes: 56000000,
  ipaUrl: '',
  releaseUrl: 'https://example.com/release',
);

Widget _harness() => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const Scaffold(body: UpdateSheet(info: _info)),
    );

/// 首帧 + 一次测速回调窗口（测试环境 HttpClient 直接回 400，5 条线路瞬间失败）。
Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(_harness());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

double? _fontSizeOfText(WidgetTester tester, String text) {
  final Finder finder = find.text(text);
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder.first).style?.fontSize;
}

void main() {
  group('UpdateSheet 字号', () {
    testWidgets('版本值按 19 号排，不再被当成缩放比放大', (WidgetTester tester) async {
      await _pump(tester);

      final double? size = _fontSizeOfText(tester, appVersionLabel);
      expect(size, isNotNull, reason: '「当前版本」的值应当渲染出来');
      // 设计值 19 × kTypeBoost × s；测试画布 800 宽时 s 被 clamp 到 1.0
      final double atUnitScale = 19 * kTypeBoost;
      expect(size!, greaterThan(atUnitScale * 0.8));
      expect(size, lessThan(atUnitScale * 1.25));
    });

    testWidgets('弹层内没有任何文本超过 60 号', (WidgetTester tester) async {
      await _pump(tester);

      final List<double> sizes = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text w) => w.style?.fontSize ?? 0)
          .where((double v) => v > 0)
          .toList();
      expect(sizes, isNotEmpty);
      // 旧写法在这里会算出 200 以上
      expect(sizes.reduce(math.max), lessThan(60));
      expect(sizes.reduce(math.min), greaterThan(8));
    });

    testWidgets('更新说明剥掉 markdown 记号后再显示', (WidgetTester tester) async {
      await _pump(tester);

      expect(find.textContaining('`'), findsNothing);
      expect(find.textContaining('本次更新'), findsOneWidget);
      expect(find.textContaining('· 修复弹窗字号被放大'), findsOneWidget);
      expect(find.textContaining('*.apk'), findsOneWidget);
    });
  });
}
