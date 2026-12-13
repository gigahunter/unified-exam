import 'package:ai_question_validation/ai_question_validation.dart';

import 'coverage_planner.dart';
import 'exporter.dart';

abstract final class BatchPromptBuilder {
  static const Set<String> calculationSubjects = {'math-b', 'ba-prof-2'};

  static const Map<String, String> subjectDisplayNames = {
    'ba-prof-1': '商業概論與數位科技',
    'ba-prof-2': '會計學與經濟學',
    'chinese': '國文',
    'english': '英文',
    'math-b': '數學(B)',
  };

  static List<ExistingQuestionSample> selectFewShotQuestions(
    GenerationTarget target,
    List<ExistingQuestionSample> subjectQuestions, {
    int limit = 2,
  }) {
    if (limit <= 0 || subjectQuestions.isEmpty) return const [];

    final candidates = subjectQuestions
        .where(
          (q) =>
              q.source != 'ai_generated' &&
              !q.id.startsWith('ai-') &&
              q.year < BatchExporter.aiSupplementYear &&
              q.type == 'single_choice' &&
              q.options.length == 4 &&
              q.stemMd.trim().isNotEmpty,
        )
        .toList(growable: false);
    if (candidates.isEmpty) return const [];

    int tierFor(ExistingQuestionSample q) {
      if (q.topicTags.contains(target.kpId) ||
          q.tcteLearningCodes.contains(target.tcteCode)) {
        return 0;
      }
      if (q.chapterId == target.chapterId) {
        return 1;
      }
      return 2;
    }

    candidates.sort((a, b) {
      final byTier = tierFor(a).compareTo(tierFor(b));
      if (byTier != 0) return byTier;
      final byYear = b.year.compareTo(a.year);
      if (byYear != 0) return byYear;
      return a.id.compareTo(b.id);
    });

    return List<ExistingQuestionSample>.unmodifiable(candidates.take(limit));
  }

  static List<String> collectExistingStemsForKp(
    GenerationTarget target,
    List<ExistingQuestionSample> subjectQuestions,
    List<String> batchGeneratedStems, {
    int limit = 15,
  }) {
    if (limit <= 0) return const [];
    final seen = <String>{};
    final result = <String>[];

    void addStem(String raw) {
      if (result.length >= limit) return;
      final compact = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (compact.isEmpty) return;
      final truncated =
          compact.length > 120 ? '${compact.substring(0, 120)}…' : compact;
      if (seen.add(truncated)) {
        result.add(truncated);
      }
    }

    for (final stem in batchGeneratedStems.reversed) {
      addStem(stem);
    }
    for (final q in subjectQuestions) {
      if (q.topicTags.contains(target.kpId) ||
          q.tcteLearningCodes.contains(target.tcteCode)) {
        addStem(q.stemMd);
      }
    }
    if (result.isEmpty) {
      for (final q in subjectQuestions) {
        if (q.chapterId == target.chapterId) {
          addStem(q.stemMd);
        }
      }
    }

    return List<String>.unmodifiable(result);
  }

  static ({String systemPrompt, String userPrompt}) buildPass1Prompt({
    required GenerationTarget target,
    required List<ExistingQuestionSample> subjectQuestions,
    List<String> batchGeneratedStems = const [],
    int fewShotLimit = 2,
  }) {
    final subjectName = subjectDisplayNames[target.subject] ?? target.subject;
    final isCalculation = calculationSubjects.contains(target.subject);
    final fewShots = selectFewShotQuestions(
      target,
      subjectQuestions,
      limit: fewShotLimit,
    );
    final existingStems = collectExistingStemsForKp(
      target,
      subjectQuestions,
      batchGeneratedStems,
    );

    final systemBuffer = StringBuffer()
      ..writeln(
        '你是一位台灣四技二專統一入學測驗（統測）$subjectName 專業命題教師。請嚴格依據下方章節摘要、知識點內文與課綱條目，設計 1 題高品質四選一單選題。',
      )
      ..writeln()
      ..writeln('[命題要求]')
      ..writeln('1. 嚴格模仿統測歷屆試題的命題語感、題幹長度、選項結構與誘答設計（四選項皆具誘答力且長度平衡）。')
      ..writeln('2. 題幹與選項必須文字自足，不可依賴外部圖片或寫出「如右圖」「如下表（未提供）」等缺漏描述；禁止任何外部圖片連結或網址；若需表格請使用純 Markdown 表格。')
      ..writeln('3. 選項必須精確包含 A、B、C、D 四個選項，`answer` 必須為 "A"、"B"、"C" 或 "D"。')
      ..writeln('4. 僅輸出符合指定 JSON Schema 的純 JSON 物件（包含 `stemMd`、`options`、`answer`、`explanationMd`、`anchorQuote`），不可輸出多餘前後說明文字。')
      ..writeln('5. JSON 字串內若包含 LaTeX 公式，反斜線須二次跳脫（例如 \\\\( ... \\\\)、\\\\frac{a}{b}），嚴禁使用雙美元符 \$\$...\$\$ 或單美元符包裹公式（貨幣金額以純文字 \$ 表示）。')
      ..writeln('6. `anchorQuote` 必須從下方【目標知識點內文】或【章節要點摘要】任一單一段落中逐字擷取長度 10 至 240 字之原文關鍵引句（不得改寫、簡化標點或跨段落拼湊）。')
      ..writeln('7. 嚴禁洗題或同義改寫：題目情境與考點角度必須與下方範例題及既有題幹明顯不同，不可僅微調數字或替換詞彙。');

    if (isCalculation) {
      systemBuffer.writeln(
        '8. 計算題先算式後誘答：若本題涉及數值、公式、分錄或圖形計算，必須先在 `explanationMd` 完整列出正確算式步驟並求得唯一正解，再分別針對 3 種常見計算錯誤（如正負號誤判、係數遺漏、期間／邊界誤算或借貸方向顛倒）設計 3 個具體且互異的誘答選項。',
      );
    }

    systemBuffer
      ..writeln()
      ..write(BlindSolvePromptBuilder.outputRules);

    final userBuffer = StringBuffer()
      ..writeln('[目標課綱與知識點]')
      ..writeln('- 科目：$subjectName（${target.subject}）')
      ..writeln('- 課綱碼：${target.tcteCode}')
      ..writeln('- 課綱條目原文：${target.officialText}')
      ..writeln(
        '- 課綱層級：${target.hierarchyPath.isEmpty ? '（無）' : target.hierarchyPath.join(' > ')}',
      )
      ..writeln('- 所屬章節：${target.chapterTitle}（${target.chapterId}）')
      ..writeln('- 章節要點摘要：')
      ..writeln(
        target.chapterSummaryMd.isEmpty ? '（無章節摘要）' : target.chapterSummaryMd,
      )
      ..writeln()
      ..writeln('- 目標知識點：${target.kpTitle}（${target.kpId}）')
      ..writeln('- 目標知識點內文：')
      ..writeln(target.kpContentMd)
      ..writeln();

    if (fewShots.isNotEmpty) {
      userBuffer.writeln('[統測風格範例題（僅供模仿語氣與難度，勿抄襲或改寫原題）]');
      for (var i = 0; i < fewShots.length; i++) {
        final q = fewShots[i];
        userBuffer
          ..writeln('範例 ${i + 1}（${q.id}）：${q.stemMd.trim()}')
          ..writeln(
            q.options.map((o) => '(${o.key}) ${o.textMd.trim()}').join('  '),
          )
          ..writeln('正解：${q.answer}｜解析：${q.explanationMd.trim()}')
          ..writeln();
      }
    }

    if (existingStems.isNotEmpty) {
      userBuffer.writeln('[既有與已生成題幹摘要（禁止重複或僅改寫以下題目）]');
      for (var i = 0; i < existingStems.length; i++) {
        userBuffer.writeln('${i + 1}. ${existingStems[i]}');
      }
      userBuffer.writeln();
    }

    userBuffer.write(
      '請針對知識點「${target.kpTitle}」（課綱碼 ${target.tcteCode}）設計 1 題全新四選一單選題，並以純 JSON 物件回傳。',
    );

    return (
      systemPrompt: systemBuffer.toString().trimRight(),
      userPrompt: userBuffer.toString().trimRight(),
    );
  }
}
