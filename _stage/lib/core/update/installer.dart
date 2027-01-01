import 'dart:io';

import 'package:flutter/services.dart';

/// Android 侧把下载好的 apk 交给系统安装器（需求 #11）。
///
/// `MainActivity` 里注册了同名 channel：缺「安装未知应用」权限时先跳设置页，
/// 拿到权限后再点一次才真正弹安装界面。其它平台直接返回 false，调用方改走
/// Release 下载页。
abstract final class ApkInstaller {
  static const MethodChannel _channel = MethodChannel('prompt_vault/install');

  /// 当前平台能否直装。
  static bool get supported {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// 成功唤起安装器返回 true；路径不存在、权限被拒、原生异常都返回 false。
  static Future<bool> install(String path) async {
    if (path.isEmpty || !supported) return false;
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'install',
        <String, Object?>{'path': path},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
