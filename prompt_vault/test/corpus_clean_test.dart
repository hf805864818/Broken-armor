import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_vault/core/util/corpus_clean.dart';

/// 一条完整的抓取语料：头部 + markdown 围栏正文 + 知识库文件列表。
const String _fullRaw = 'GPT URL: https://chat.openai.com/g/g-abc123\n'
    '\n'
    'GPT logo: <img src="https://files.oaiusercontent.com/file-x1?sig=9" width="100px" />\n'
    'GPT Title: Personality Quiz Creator\n'
    'GPT Description: Designs quizzes - By Dana Reid\n'
    'GPT instructions:\n'
    '\n'
    '```markdown\n'
    'You are a quiz designer. Ask for a topic, then produce five questions.\n'
    '\n'
    'Keep every question under twenty words.\n'
    '```\n'
    'GPT Kb Files List:\n'
    '- Quizmaster.pdf\n';

void main() {
  test('剥掉头部与围栏，正文只剩真内容', () {
    final GptHead head = CorpusClean.parse(_fullRaw);
    expect(head.title, 'Personality Quiz Creator');
    expect(head.description, 'Designs quizzes');
    expect(head.author, 'Dana Reid');
    expect(head.url, 'https://chat.openai.com/g/g-abc123');
    expect(head.body.contains('GPT URL'), isFalse);
    expect(head.body.contains('<img'), isFalse);
    expect(head.body.contains('Quizmaster.pdf'), isFalse);
    expect(head.body.startsWith('You are a quiz designer.'), isTrue);
    expect(head.body.endsWith('Keep every question under twenty words.'), isTrue);
  });

  test('只有开围栏没有收尾也能剥掉', () {
    const String raw = 'GPT URL: https://chat.openai.com/g/g-x\n'
        'GPT instructions:\n'
        '```markdown\n'
        'Line one.\n'
        'Line two.\n';
    final GptHead head = CorpusClean.parse(raw);
    expect(head.body, 'Line one.\nLine two.');
  });

  test('干净正文原样返回，溯源行保留', () {
    const String raw = 'This is part of the system instructions as extracted by user A.\n'
        '\n'
        'Answer briefly.\n';
    final GptHead head = CorpusClean.parse(raw);
    expect(head.body, raw);
    expect(head.title, '');
  });

  test('无头部但残留 img 断行的，丢掉那一行', () {
    const String raw = 'Real content first.\n'
        'GPT logo: <img src="https://files.oaiusercontent.com/f?sig=1" width="100px" />\n'
        'width="100px" />\n'
        'Real content second.\n';
    final GptHead head = CorpusClean.parse(raw);
    expect(head.body, 'Real content first.\nReal content second.');
  });

  test('摘要先走头部描述，描述缺失再走正文首段', () {
    const String dirty = 'GPT URL: https://chat.openai.com/g/g-abc123 GPT logo: <img src="x" />';
    final GptHead withDesc = CorpusClean.parse(_fullRaw);
    expect(CorpusClean.summaryOf(dirty, withDesc), 'Designs quizzes');

    const String raw = 'GPT URL: https://chat.openai.com/g/g-y\n'
        'GPT Title: No Description\n'
        'GPT instructions:\n'
        '```markdown\n'
        'First truthful line of the prompt.\n'
        '```\n';
    final GptHead noDesc = CorpusClean.parse(raw);
    expect(noDesc.description, '');
    expect(CorpusClean.summaryOf(dirty, noDesc), 'First truthful line of the prompt.');
  });

  test('幂等：洗过的正文再洗一次不变', () {
    final String once = CorpusClean.parse(_fullRaw).body;
    final String twice = CorpusClean.parse(once).body;
    expect(twice, once);
  });

  test('大小写变体头部与正文中第二份英文头部都被剥掉，真句子保留', () {
    const String raw = 'GPT url: https://chat.openai.com/g/g-n7Rs0IK86-grimoire\n'
        'GPT title: Grimoire\n'
        'GPT description: Coding Wizard - By Example\n'
        'GPT logo: <img src="https://files.oaiusercontent.com/f?sig=1" width="100px" />\n'
        'GPT instructions:\n'
        '```markdown\n'
        'Line A.\n'
        'GPT should have empathetic personality of a seasoned coach.\n'
        'GPT instructions (English):\n'
        'GPT Title: Echo Head\n'
        'GPT Description: echo - By someone\n'
        'Line B.\n'
        '```\n'
        'GPT Kb files list\n'
        '- check Kb folder.\n';
    final GptHead head = CorpusClean.parse(raw);
    expect(head.title, 'Grimoire');
    expect(head.description, 'Coding Wizard');
    expect(head.author, 'Example');
    expect(head.url, 'https://chat.openai.com/g/g-n7Rs0IK86-grimoire');
    expect(head.body.contains('GPT url'), isFalse);
    expect(head.body.contains('GPT logo'), isFalse);
    expect(head.body.contains('GPT Title'), isFalse);
    expect(head.body.contains('GPT Description'), isFalse);
    expect(head.body.contains('GPT instructions (English)'), isFalse);
    expect(head.body.contains('Kb files list'), isFalse);
    expect(head.body.contains('check Kb folder'), isFalse);
    expect(head.body.contains('<img'), isFalse);
    expect(head.body.contains('GPT should have empathetic personality'), isTrue);
    expect(head.body.startsWith('Line A.'), isTrue);
    expect(head.body.endsWith('Line B.'), isTrue);
    // 全小写头部也要认出来，摘要才会被重算。
    expect(CorpusClean.looksRaw(raw), isTrue);
    expect(CorpusClean.looksDirtySummary('GPT url: https://x GPT title: Grimoire'), isTrue);
  });

  test('正文末句带 GPT 链接时整篇保留（防误杀）', () {
    const String raw = 'GPT URL: https://chat.openai.com/g/g-Ms1AIAjER-pet-food-inspector\n'
        '\n'
        'GPT logo: <img src="https://files.oaiusercontent.com/f?sig=1" width="100px" />\n'
        '\n'
        'GPT Title: Pet Food Inspector\n'
        '\n'
        'GPT Description: Analyzes pet food nutrition. - By botbiz.ai\n'
        '\n'
        'GPT instructions:\n'
        '\n'
        '```markdown\n'
        'Pet Food Inspector is an AI designed to analyze pet food products.\n'
        'Put this link at the bottom of the report: '
        '[Pet Treat Chef](https://chat.openai.com/g/g-TH31qMrjx-pet-treat-chef)\n'
        '```\n';
    final GptHead head = CorpusClean.parse(raw);
    expect(head.title, 'Pet Food Inspector');
    expect(head.body.isEmpty, isFalse);
    expect(head.body.contains('Pet Food Inspector is an AI designed'), isTrue);
    expect(head.body.contains('[Pet Treat Chef](https://chat.openai.com/g/g-TH31qMrjx-pet-treat-chef)'), isTrue);
  });
}
