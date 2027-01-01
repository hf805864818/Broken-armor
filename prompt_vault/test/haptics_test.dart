import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prompt_vault/core/motion/haptics.dart';

/// 平台通道回传的震动类型字符串（`HapticFeedback.vibrate` 的唯一参数）。
const String kSelection = 'HapticFeedbackType.selectionClick';
const String kLight = 'HapticFeedbackType.lightImpact';
const String kMedium = 'HapticFeedbackType.mediumImpact';
const String kHeavy = 'HapticFeedbackType.heavyImpact';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> fired = <String>[];

  void trapVibrate() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform,
            (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        fired.add('${call.arguments}');
      }
      return null;
    });
  }

  setUp(() {
    fired.clear();
    Haptics.instance.reset();
    trapVibrate();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('默认态：开启 + 中等档；未知档位回落中等', () {
    expect(Haptics.instance.enabled, isTrue);
    expect(Haptics.instance.level, HapticLevel.medium);

    expect(HapticLevel.parse('light'), HapticLevel.light);
    expect(HapticLevel.parse('heavy'), HapticLevel.heavy);
    expect(HapticLevel.parse('off'), HapticLevel.medium);
    expect(HapticLevel.parse(null), HapticLevel.medium);
    expect(HapticLevel.parse(3), HapticLevel.medium);
  });

  test('bind 读回关闭态与档位，setter 双键写盘', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Haptics.prefsEnabled: false,
      Haptics.prefsLevel: 'light',
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    Haptics.instance.bind(prefs);
    expect(Haptics.instance.enabled, isFalse);
    expect(Haptics.instance.level, HapticLevel.light);

    Haptics.instance.setEnabled(true);
    Haptics.instance.setLevel(HapticLevel.heavy);
    expect(prefs.getBool(Haptics.prefsEnabled), isTrue);
    expect(prefs.getString(Haptics.prefsLevel), 'heavy');

    // 关掉后重新 bind 读回同一状态。
    Haptics.instance.setEnabled(false);
    Haptics.instance.bind(await SharedPreferences.getInstance());
    expect(Haptics.instance.enabled, isFalse);
    expect(Haptics.instance.level, HapticLevel.heavy);
  });

  test('bind(null) 不改内存值，也不抛', () {
    Haptics.instance.setLevel(HapticLevel.light);
    Haptics.instance.bind(null);
    expect(Haptics.instance.level, HapticLevel.light);
    expect(Haptics.instance.enabled, isTrue);
  });

  testWidgets('三档 × 三语义的类型映射', (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());

    Haptics.instance.setLevel(HapticLevel.light);
    Haptics.instance.select();
    Haptics.instance.tap();
    Haptics.instance.confirm();
    await tester.pump();
    expect(fired, <String>[kSelection, kSelection, kLight]);
    fired.clear();

    Haptics.instance.setLevel(HapticLevel.medium);
    Haptics.instance.select();
    Haptics.instance.tap();
    Haptics.instance.confirm();
    await tester.pump();
    expect(fired, <String>[kSelection, kLight, kMedium]);
    fired.clear();

    Haptics.instance.setLevel(HapticLevel.heavy);
    Haptics.instance.select();
    Haptics.instance.tap();
    Haptics.instance.confirm();
    await tester.pump();
    expect(fired, <String>[kLight, kMedium, kHeavy]);
  });

  testWidgets('关闭后三档三语义全部静默', (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    Haptics.instance.setEnabled(false);

    for (final HapticLevel v in HapticLevel.values) {
      Haptics.instance.setLevel(v);
      Haptics.instance.select();
      Haptics.instance.tap();
      Haptics.instance.confirm();
    }
    await tester.pump();
    expect(fired, isEmpty);
  });
}
