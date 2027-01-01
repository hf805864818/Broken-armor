/// 交流群与社区入口 —— 唯一真源（开发文档 §6.14）。
/// 群号只允许出现在本文件；`lib/` 其他位置不得出现字面群号。
library;

class QqGroup {
  const QqGroup({required this.label, required this.number});

  /// 群名，例如 `QQ 群 1`
  final String label;

  /// 群号（纯数字字符串，不做任何格式化）
  final String number;
}

/// 顺序与编号即真源：1 / 3 / 4 / 5，没有「QQ 群 2」，不补号不重排。
const List<QqGroup> qqGroups = <QqGroup>[
  QqGroup(label: 'QQ 群 1', number: '491698568'),
  QqGroup(label: 'QQ 群 3', number: '694080138'),
  QqGroup(label: 'QQ 群 4', number: '421110856'),
  QqGroup(label: 'QQ 群 5', number: '519670339'),
];

const String telegramChannel = 'https://t.me/Aivbox';
const String telegramChannelHandle = '@Aivbox';
const String repoOwner = 'vbox-Ai';
const String repoName = 'Broken-armor';
const String repoUrl = 'https://github.com/vbox-Ai/Broken-armor';
