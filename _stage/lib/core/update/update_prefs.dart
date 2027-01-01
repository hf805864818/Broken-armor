/// 更新检查的本地记忆（需求 #11）：24h 节流窗口 + 用户跳过的 tag。
library;

abstract final class UpdatePrefs {
  /// 上次检查完成的毫秒时间戳。
  static const String lastCheck = 'update.lastCheck';

  /// 用户点过「稍后再说」的版本 tag，下次不再打扰（设置页手点仍会查）。
  static const String skippedTag = 'update.skippedTag';

  /// 启动检查的静默窗口。
  static const Duration interval = Duration(hours: 24);
}
