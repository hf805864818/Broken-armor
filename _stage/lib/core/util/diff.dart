import 'dart:math' as math;

/// 行级 diff 结果（§14.1 屏 08 用）。
enum DiffKind { context, add, remove }

class DiffLine {
  const DiffLine({
    required this.kind,
    required this.text,
    this.oldNo,
    this.newNo,
    this.hunk,
  });

  final DiffKind kind;
  final String text;
  final int? oldNo;
  final int? newNo;

  /// 非空表示该行是 hunk 头（`@@ -a,b +c,d @@`）。
  final String? hunk;

  bool get isHunkHeader => hunk != null;
  bool get isAdd => kind == DiffKind.add;
  bool get isRemove => kind == DiffKind.remove;
  bool get isChanged => kind != DiffKind.context;
}

/// 统计增量（+48 / −12）。
class DiffStat {
  const DiffStat(this.added, this.removed);
  final int added;
  final int removed;
}

class DiffResult {
  const DiffResult({required this.lines, required this.stat, required this.hunks});

  final List<DiffLine> lines;
  final DiffStat stat;

  /// hunk 数量（用于「仅看变更」的判断）。
  final int hunks;

  bool get isEmpty => stat.added == 0 && stat.removed == 0;
}

/// 行级 LCS diff。超过 4000 行时退化为整段替换，避免 O(n·m) 卡顿。
DiffResult diffLines(String oldText, String newText, {int context = 3}) {
  final a = oldText.split('\n');
  final b = newText.split('\n');

  if (a.length > 4000 || b.length > 4000) {
    final lines = <DiffLine>[
      for (var i = 0; i < a.length; i++)
        DiffLine(kind: DiffKind.remove, text: a[i], oldNo: i + 1),
      for (var i = 0; i < b.length; i++)
        DiffLine(kind: DiffKind.add, text: b[i], newNo: i + 1),
    ];
    return DiffResult(
      lines: lines,
      stat: DiffStat(b.length, a.length),
      hunks: 1,
    );
  }

  final n = a.length;
  final m = b.length;
  // dp[i][j] = LCS 长度
  final dp = List<List<int>>.generate(
    n + 1,
    (_) => List<int>.filled(m + 1, 0),
    growable: false,
  );
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = a[i] == b[j] ? dp[i + 1][j + 1] + 1 : math.max(dp[i + 1][j], dp[i][j + 1]);
    }
  }

  final raw = <DiffLine>[];
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      raw.add(DiffLine(kind: DiffKind.context, text: a[i], oldNo: i + 1, newNo: j + 1));
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      raw.add(DiffLine(kind: DiffKind.remove, text: a[i], oldNo: i + 1));
      i++;
    } else {
      raw.add(DiffLine(kind: DiffKind.add, text: b[j], newNo: j + 1));
      j++;
    }
  }
  while (i < n) {
    raw.add(DiffLine(kind: DiffKind.remove, text: a[i], oldNo: i + 1));
    i++;
  }
  while (j < m) {
    raw.add(DiffLine(kind: DiffKind.add, text: b[j], newNo: j + 1));
    j++;
  }

  var added = 0;
  var removed = 0;
  for (final line in raw) {
    if (line.isAdd) added++;
    if (line.isRemove) removed++;
  }

  return DiffResult(
    lines: _withHunks(raw, context),
    stat: DiffStat(added, removed),
    hunks: _countHunks(raw, context),
  );
}

List<DiffLine> _withHunks(List<DiffLine> raw, int context) {
  final keep = List<bool>.filled(raw.length, false);
  for (var k = 0; k < raw.length; k++) {
    if (!raw[k].isChanged) continue;
    final lo = math.max(0, k - context);
    final hi = math.min(raw.length - 1, k + context);
    for (var x = lo; x <= hi; x++) {
      keep[x] = true;
    }
  }
  final out = <DiffLine>[];
  var inHunk = false;
  for (var k = 0; k < raw.length; k++) {
    if (!keep[k]) {
      if (inHunk) {
        out.add(const DiffLine(kind: DiffKind.context, text: '', hunk: '…'));
        inHunk = false;
      }
      continue;
    }
    if (!inHunk) {
      var oldLen = 0;
      var newLen = 0;
      var oldStart = 1;
      var newStart = 1;
      for (var x = k; x < raw.length && keep[x]; x++) {
        if (raw[x].oldNo != null) {
          oldStart = oldStart == 1 && oldLen == 0 ? raw[x].oldNo! : oldStart;
          oldLen++;
        }
        if (raw[x].newNo != null) {
          newStart = newStart == 1 && newLen == 0 ? raw[x].newNo! : newStart;
          newLen++;
        }
      }
      out.add(DiffLine(
        kind: DiffKind.context,
        text: '',
        hunk: '@@ -$oldStart,$oldLen +$newStart,$newLen @@',
      ));
      inHunk = true;
    }
    out.add(raw[k]);
  }
  return out;
}

int _countHunks(List<DiffLine> raw, int context) {
  var hunks = 0;
  var inHunk = false;
  var gap = 0;
  for (final line in raw) {
    if (line.isChanged) {
      if (!inHunk) {
        hunks++;
        inHunk = true;
      }
      gap = 0;
    } else if (inHunk) {
      gap++;
      if (gap > context * 2) {
        inHunk = false;
      }
    }
  }
  return hunks;
}
