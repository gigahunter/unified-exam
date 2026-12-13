import 'dart:convert';
import 'dart:io';

import 'package:ai_question_validation/ai_question_validation.dart';

enum BatchOutcomeStatus {
  passed('passed'),
  flagged('flagged'),
  error('error'),
  dedupRejected('dedup_rejected');

  const BatchOutcomeStatus(this.wireName);

  final String wireName;

  static BatchOutcomeStatus? tryParse(String? raw) {
    return switch (raw?.trim()) {
      'passed' => BatchOutcomeStatus.passed,
      'flagged' => BatchOutcomeStatus.flagged,
      'error' => BatchOutcomeStatus.error,
      'dedup_rejected' => BatchOutcomeStatus.dedupRejected,
      _ => null,
    };
  }
}

final class BatchQuestionRecord {
  const BatchQuestionRecord({
    required this.taskKey,
    required this.subject,
    required this.tcteCode,
    required this.chapterId,
    required this.kpId,
    required this.kpTitle,
    required this.status,
    this.stemMd = '',
    this.options = const [],
    this.answer = '',
    this.explanationMd = '',
    this.anchorQuote,
    this.verdict,
    this.pass1Model,
    this.pass2Model,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.costUsd = 0.0,
    this.dedupSimilarity,
    this.dedupMatchedId,
    this.errorMessage,
    this.publishedId,
  });

  final String taskKey;
  final String subject;
  final String tcteCode;
  final String chapterId;
  final String kpId;
  final String kpTitle;
  final BatchOutcomeStatus status;
  final String stemMd;
  final List<ValidationOptionInput> options;
  final String answer;
  final String explanationMd;
  final String? anchorQuote;
  final AiQuestionVerdict? verdict;
  final String? pass1Model;
  final String? pass2Model;
  final int inputTokens;
  final int outputTokens;
  final double costUsd;
  final double? dedupSimilarity;
  final String? dedupMatchedId;
  final String? errorMessage;
  final String? publishedId;

  BatchQuestionRecord withPublishedId(String id) => BatchQuestionRecord(
        taskKey: taskKey,
        subject: subject,
        tcteCode: tcteCode,
        chapterId: chapterId,
        kpId: kpId,
        kpTitle: kpTitle,
        status: status,
        stemMd: stemMd,
        options: options,
        answer: answer,
        explanationMd: explanationMd,
        anchorQuote: anchorQuote,
        verdict: verdict,
        pass1Model: pass1Model,
        pass2Model: pass2Model,
        inputTokens: inputTokens,
        outputTokens: outputTokens,
        costUsd: costUsd,
        dedupSimilarity: dedupSimilarity,
        dedupMatchedId: dedupMatchedId,
        errorMessage: errorMessage,
        publishedId: id,
      );

  BatchQuestionRecord withStatus(
    BatchOutcomeStatus newStatus, {
    bool clearPublishedId = false,
  }) =>
      BatchQuestionRecord(
        taskKey: taskKey,
        subject: subject,
        tcteCode: tcteCode,
        chapterId: chapterId,
        kpId: kpId,
        kpTitle: kpTitle,
        status: newStatus,
        stemMd: stemMd,
        options: options,
        answer: answer,
        explanationMd: explanationMd,
        anchorQuote: anchorQuote,
        verdict: verdict,
        pass1Model: pass1Model,
        pass2Model: pass2Model,
        inputTokens: inputTokens,
        outputTokens: outputTokens,
        costUsd: costUsd,
        dedupSimilarity: dedupSimilarity,
        dedupMatchedId: dedupMatchedId,
        errorMessage: errorMessage,
        publishedId: clearPublishedId ? null : publishedId,
      );

  Map<String, dynamic> toJson() => {
        if (publishedId != null) 'id': publishedId,
        'taskKey': taskKey,
        'subject': subject,
        'tcteCode': tcteCode,
        'chapterId': chapterId,
        'kpId': kpId,
        'kpTitle': kpTitle,
        'tcteLearningCodes': [tcteCode],
        'status': status.wireName,
        'stemMd': stemMd,
        'options': options
            .map((o) => {'key': o.key, 'textMd': o.textMd})
            .toList(growable: false),
        'answer': answer,
        'explanationMd': explanationMd,
        if (anchorQuote != null) 'anchorQuote': anchorQuote,
        if (pass1Model != null) 'pass1Model': pass1Model,
        if (pass2Model != null) 'pass2Model': pass2Model,
        'inputTokens': inputTokens,
        'outputTokens': outputTokens,
        'costUsd': costUsd,
        if (verdict != null) 'verdict': verdict!.toJson(),
        if (dedupSimilarity != null) 'dedupSimilarity': dedupSimilarity,
        if (dedupMatchedId != null) 'dedupMatchedId': dedupMatchedId,
        if (errorMessage != null) 'errorMessage': errorMessage,
      };

  static BatchQuestionRecord fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] as List<dynamic>? ?? const [];
    final options = <ValidationOptionInput>[];
    for (final rawOpt in rawOptions) {
      if (rawOpt is Map) {
        options.add(
          ValidationOptionInput(
            key: (rawOpt['key'] ?? '').toString(),
            textMd: (rawOpt['textMd'] ?? '').toString(),
          ),
        );
      }
    }
    final verdictRaw = json['verdict'];
    final verdict = verdictRaw is Map
        ? AiQuestionVerdict.tryParseJson(jsonEncode(verdictRaw))
        : null;

    return BatchQuestionRecord(
      publishedId: json['id'] as String?,
      taskKey: (json['taskKey'] ?? '').toString(),
      subject: (json['subject'] ?? '').toString(),
      tcteCode: (json['tcteCode'] ?? '').toString(),
      chapterId: (json['chapterId'] ?? '').toString(),
      kpId: (json['kpId'] ?? '').toString(),
      kpTitle: (json['kpTitle'] ?? '').toString(),
      status: BatchOutcomeStatus.tryParse(json['status'] as String?) ??
          BatchOutcomeStatus.error,
      stemMd: (json['stemMd'] ?? '').toString(),
      options: List<ValidationOptionInput>.unmodifiable(options),
      answer: (json['answer'] ?? '').toString(),
      explanationMd: (json['explanationMd'] ?? '').toString(),
      anchorQuote: json['anchorQuote'] as String?,
      verdict: verdict,
      pass1Model: json['pass1Model'] as String?,
      pass2Model: json['pass2Model'] as String?,
      inputTokens: (json['inputTokens'] as num?)?.toInt() ?? 0,
      outputTokens: (json['outputTokens'] as num?)?.toInt() ?? 0,
      costUsd: (json['costUsd'] as num?)?.toDouble() ?? 0.0,
      dedupSimilarity: (json['dedupSimilarity'] as num?)?.toDouble(),
      dedupMatchedId: json['dedupMatchedId'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

final class BatchExportResult {
  const BatchExportResult({
    required this.batchId,
    required this.batchToken,
    required this.passedCount,
    required this.flaggedCount,
    required this.errorCount,
    required this.dedupRejectedCount,
    required this.suspiciousRate,
    required this.reportFile,
    required this.reviewFile,
    required this.publishedFiles,
    required this.stagingFiles,
  });

  final String batchId;
  final String batchToken;
  final int passedCount;
  final int flaggedCount;
  final int errorCount;
  final int dedupRejectedCount;
  final double suspiciousRate;
  final File reportFile;
  final File reviewFile;
  final List<File> publishedFiles;
  final List<File> stagingFiles;
}

abstract final class BatchExporter {
  static const String pipelineVersion = '1.0.0';
  static const int aiSupplementYear = 900;

  static final RegExp validBatchIdRegex = RegExp(
    r'^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$',
  );
  static final RegExp validSubjectRegex = RegExp(
    r'^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$',
  );

  static String validateBatchId(String batchId) {
    if (!validBatchIdRegex.hasMatch(batchId) || batchId.contains('..')) {
      throw ArgumentError.value(
        batchId,
        'batchId',
        'batchId 僅允許英數與 ._- 且不可含 ..',
      );
    }
    return batchId;
  }

  static String validateSubjectSlug(String subject) {
    if (!validSubjectRegex.hasMatch(subject)) {
      throw ArgumentError.value(
        subject,
        'subject',
        'subject 僅允許小寫英數與連字號 slug',
      );
    }
    return subject;
  }

  static String sanitizeBatchToken(String batchId) {
    validateBatchId(batchId);
    final token = batchId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (token.isEmpty) {
      throw ArgumentError.value(
        batchId,
        'batchId',
        'batchId 正規化為純 [a-z0-9] 後不可為空',
      );
    }
    return token;
  }

  static String formatIsoDate(DateTime date) {
    final utc = date.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static BatchExportResult export({
    required Directory repoRoot,
    required String batchId,
    required List<BatchQuestionRecord> records,
    required bool dryPublish,
    required Map<String, String> curriculumIndexVersionBySubject,
    DateTime? date,
    Directory? runsRootDir,
  }) {
    validateBatchId(batchId);
    final batchToken = sanitizeBatchToken(batchId);
    final dateStr = formatIsoDate(date ?? DateTime.now());

    final sortedRecords = List<BatchQuestionRecord>.of(records)
      ..sort((a, b) => a.taskKey.compareTo(b.taskKey));

    final passedBySubject = <String, List<BatchQuestionRecord>>{};
    final normalizedRecords = <BatchQuestionRecord>[];
    final nonPassedRecords = <BatchQuestionRecord>[];
    final seqBySubject = <String, int>{};

    var passedCount = 0;
    var flaggedCount = 0;
    var errorCount = 0;
    var dedupCount = 0;
    var totalInputTokens = 0;
    var totalOutputTokens = 0;
    var totalCostUsd = 0.0;

    for (final r in sortedRecords) {
      totalInputTokens += r.inputTokens;
      totalOutputTokens += r.outputTokens;
      totalCostUsd += r.costUsd;

      final isValidPassed = r.status == BatchOutcomeStatus.passed &&
          r.verdict != null &&
          r.verdict!.structuralGatePassed &&
          r.verdict!.agreed == true;

      if (isValidPassed) {
        final nextSeq = (seqBySubject[r.subject] ?? 0) + 1;
        seqBySubject[r.subject] = nextSeq;
        final id = 'ai-${r.subject}-$batchToken-$nextSeq';
        final withId = r.withPublishedId(id);
        passedBySubject.putIfAbsent(r.subject, () => []).add(withId);
        normalizedRecords.add(withId);
        passedCount++;
      } else {
        final normalized = r.status == BatchOutcomeStatus.passed
            ? r.withStatus(BatchOutcomeStatus.flagged, clearPublishedId: true)
            : r;
        normalizedRecords.add(normalized);
        nonPassedRecords.add(normalized);
        switch (normalized.status) {
          case BatchOutcomeStatus.passed:
          case BatchOutcomeStatus.flagged:
            flaggedCount++;
          case BatchOutcomeStatus.error:
            errorCount++;
          case BatchOutcomeStatus.dedupRejected:
            dedupCount++;
        }
      }
    }

    final evaluatedCount = passedCount + flaggedCount + errorCount;
    final suspiciousCount = flaggedCount + errorCount;
    final suspiciousRate =
        evaluatedCount > 0 ? suspiciousCount / evaluatedCount : 0.0;

    if (!dryPublish) {
      _assertNoBatchTokenCollision(
        repoRoot: repoRoot,
        batchId: batchId,
        batchToken: batchToken,
        subjectsToPublish: passedBySubject.keys,
      );
    }

    final batchDir = Directory('${repoRoot.path}/data/ai-batches/$batchId')
      ..createSync(recursive: true);

    final reportJson = <String, dynamic>{
      'schemaVersion': 1,
      'batchId': batchId,
      'batchToken': batchToken,
      'generatedAt': dateStr,
      'dryPublish': dryPublish,
      'specVersion': ValidationSpecConstants.specVersion,
      'pipelineVersion': pipelineVersion,
      'summary': {
        'total': normalizedRecords.length,
        'evaluated': evaluatedCount,
        'passed': passedCount,
        'flagged': flaggedCount,
        'error': errorCount,
        'dedupRejected': dedupCount,
        'suspiciousCount': suspiciousCount,
        'suspiciousRate': suspiciousRate,
        'totalInputTokens': totalInputTokens,
        'totalOutputTokens': totalOutputTokens,
        'totalCostUsd': totalCostUsd,
      },
      'questions':
          normalizedRecords.map((r) => r.toJson()).toList(growable: false),
    };

    final reportFile = File('${batchDir.path}/report.json');
    reportFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(reportJson)}\n',
    );

    final reviewFile = File('${batchDir.path}/review.md');
    reviewFile.writeAsStringSync(renderReviewMarkdown(reportJson));

    final runsBase = runsRootDir ??
        Directory('${repoRoot.path}/tools/ai_batch_cli/.runs/$batchId');
    runsBase.createSync(recursive: true);
    final stagingFiles = <File>[];

    final flaggedFile = File('${runsBase.path}/flagged.json');
    flaggedFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({
        'batchId': batchId,
        'generatedAt': dateStr,
        'items': nonPassedRecords.map((r) => r.toJson()).toList(growable: false),
      })}\n',
    );
    stagingFiles.add(flaggedFile);

    final publishedFiles = <File>[];
    if (dryPublish) {
      final dryBundles = <String, dynamic>{};
      for (final entry in passedBySubject.entries) {
        dryBundles[entry.key] = _buildPublishedBundle(
          subject: entry.key,
          batchId: batchId,
          batchToken: batchToken,
          dateStr: dateStr,
          curriculumIndexVersion:
              curriculumIndexVersionBySubject[entry.key] ?? '108',
          newRecords: entry.value,
          existingQuestions: const [],
        );
      }
      final dryFile = File('${runsBase.path}/dry_publish_passed.json');
      dryFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(dryBundles)}\n',
      );
      stagingFiles.add(dryFile);
    } else {
      for (final entry in passedBySubject.entries) {
        final subject = entry.key;
        final outDir = Directory('${repoRoot.path}/data/questions/$subject')
          ..createSync(recursive: true);
        final outFile = File('${outDir.path}/ai-supplement.json');

        final existingQuestions = <Map<String, dynamic>>[];
        if (outFile.existsSync()) {
          final existingDoc = jsonDecode(outFile.readAsStringSync());
          if (existingDoc is Map<String, dynamic>) {
            final newIds = entry.value.map((r) => r.publishedId).toSet();
            final batchPrefix = 'ai-$subject-$batchToken-';
            for (final rawQ
                in existingDoc['questions'] as List<dynamic>? ?? const []) {
              if (rawQ is! Map<String, dynamic>) continue;
              final qId = (rawQ['id'] ?? '').toString();
              if (qId.startsWith(batchPrefix) || newIds.contains(qId)) {
                continue;
              }
              existingQuestions.add(Map<String, dynamic>.of(rawQ));
            }
          }
        }

        final bundle = _buildPublishedBundle(
          subject: subject,
          batchId: batchId,
          batchToken: batchToken,
          dateStr: dateStr,
          curriculumIndexVersion:
              curriculumIndexVersionBySubject[subject] ?? '108',
          newRecords: entry.value,
          existingQuestions: existingQuestions,
        );
        outFile.writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(bundle)}\n',
        );
        publishedFiles.add(outFile);
      }
    }

    return BatchExportResult(
      batchId: batchId,
      batchToken: batchToken,
      passedCount: passedCount,
      flaggedCount: flaggedCount,
      errorCount: errorCount,
      dedupRejectedCount: dedupCount,
      suspiciousRate: suspiciousRate,
      reportFile: reportFile,
      reviewFile: reviewFile,
      publishedFiles: List<File>.unmodifiable(publishedFiles),
      stagingFiles: List<File>.unmodifiable(stagingFiles),
    );
  }

  static void _assertNoBatchTokenCollision({
    required Directory repoRoot,
    required String batchId,
    required String batchToken,
    required Iterable<String> subjectsToPublish,
  }) {
    final batchesDir = Directory('${repoRoot.path}/data/ai-batches');
    var hasSameBatchReport = false;
    if (batchesDir.existsSync()) {
      for (final entity in batchesDir.listSync().whereType<Directory>()) {
        final reportFile = File('${entity.path}/report.json');
        if (!reportFile.existsSync()) continue;
        try {
          final doc = jsonDecode(reportFile.readAsStringSync());
          if (doc is! Map) continue;
          final existingBatchId = (doc['batchId'] ?? '').toString().trim();
          final rawToken = (doc['batchToken'] ?? '').toString().trim();
          final existingToken = rawToken.isNotEmpty
              ? rawToken
              : existingBatchId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
          if (existingBatchId == batchId) {
            hasSameBatchReport = true;
            continue;
          }
          if (existingToken == batchToken) {
            throw ArgumentError.value(
              batchId,
              'batchId',
              'batchToken "$batchToken" 與既有批次衝突，禁止靜默覆寫',
            );
          }
        } on FormatException {
          continue;
        }
      }
    }

    for (final subject in subjectsToPublish) {
      final outFile = File('${repoRoot.path}/data/questions/$subject/ai-supplement.json');
      if (!outFile.existsSync()) continue;
      try {
        final doc = jsonDecode(outFile.readAsStringSync());
        if (doc is! Map) continue;
        final batchPrefix = 'ai-$subject-$batchToken-';
        for (final rawQ in doc['questions'] as List<dynamic>? ?? const []) {
          if (rawQ is! Map) continue;
          final qId = (rawQ['id'] ?? '').toString();
          if (qId.startsWith(batchPrefix) && !hasSameBatchReport) {
            throw ArgumentError.value(
              batchId,
              'batchId',
              'batchToken "$batchToken" 與既有批次衝突，禁止靜默覆寫',
            );
          }
        }
      } on FormatException {
        continue;
      }
    }
  }

  static Map<String, dynamic> _buildPublishedBundle({
    required String subject,
    required String batchId,
    required String batchToken,
    required String dateStr,
    required String curriculumIndexVersion,
    required List<BatchQuestionRecord> newRecords,
    required List<Map<String, dynamic>> existingQuestions,
  }) {
    final pass1Model = newRecords
            .map((r) => r.pass1Model?.trim() ?? '')
            .firstWhere((m) => m.isNotEmpty, orElse: () => 'unknown');
    final pass2Model = newRecords
            .map((r) => r.pass2Model?.trim() ?? '')
            .firstWhere((m) => m.isNotEmpty, orElse: () => pass1Model);

    final merged = <Map<String, dynamic>>[...existingQuestions];
    for (final r in newRecords) {
      merged.add({
        'id': r.publishedId,
        'subject': r.subject,
        'year': aiSupplementYear,
        'questionNumber': 1,
        'groupId': null,
        'groupOrder': null,
        'type': 'single_choice',
        'chapterId': r.chapterId,
        'topicTags': [r.kpId],
        'tcteLearningCodes': [r.tcteCode],
        'stemMd': r.stemMd,
        'options': r.options
            .map((o) => {'key': o.key, 'textMd': o.textMd})
            .toList(growable: false),
        'answer': r.answer,
        'explanationMd': r.explanationMd,
        'images': const <dynamic>[],
        'isDeprecated': false,
        'revision': 1,
      });
    }

    for (var i = 0; i < merged.length; i++) {
      merged[i]['questionNumber'] = i + 1;
    }

    return {
      'schemaVersion': 1,
      'subject': subject,
      'year': aiSupplementYear,
      'source': 'ai_generated',
      'provenance': {
        'sourceUrl':
            'https://github.com/gigahunter/unified-exam/tree/main/data/ai-batches/$batchId',
        'retrievedAt': dateStr,
        'model': pass1Model,
        'pass2Model': pass2Model,
        'specVersion': ValidationSpecConstants.specVersion,
        'pipelineVersion': pipelineVersion,
        'curriculumIndexVersion': curriculumIndexVersion,
      },
      'curriculumGeneration': '108',
      'groups': const <dynamic>[],
      'questions': merged,
    };
  }

  static String renderReviewMarkdown(Map<String, dynamic> reportJson) {
    final batchId = (reportJson['batchId'] ?? '').toString();
    final batchToken = (reportJson['batchToken'] ?? '').toString();
    final generatedAt = (reportJson['generatedAt'] ?? '').toString();
    final dryPublish = reportJson['dryPublish'] == true;
    final summary = reportJson['summary'] as Map<String, dynamic>? ?? const {};
    final total = (summary['total'] as num?)?.toInt() ?? 0;
    final passed = (summary['passed'] as num?)?.toInt() ?? 0;
    final flagged = (summary['flagged'] as num?)?.toInt() ?? 0;
    final error = (summary['error'] as num?)?.toInt() ?? 0;
    final dedup = (summary['dedupRejected'] as num?)?.toInt() ?? 0;
    final rate = ((summary['suspiciousRate'] as num?)?.toDouble() ?? 0.0) * 100;
    final inputTok = (summary['totalInputTokens'] as num?)?.toInt() ?? 0;
    final outputTok = (summary['totalOutputTokens'] as num?)?.toInt() ?? 0;
    final cost = (summary['totalCostUsd'] as num?)?.toDouble() ?? 0.0;

    final buf = StringBuffer()
      ..writeln('# 批次 AI 補充題審題報告：$batchId')
      ..writeln()
      ..writeln('- **產出日期**：$generatedAt')
      ..writeln('- **Batch Token**：`$batchToken`')
      ..writeln('- **模式**：${dryPublish ? 'Dry-Publish（未寫入發布檔）' : '正式發布候選'}')
      ..writeln(
        '- **Spec / Pipeline 版本**：${reportJson['specVersion']} / ${reportJson['pipelineVersion']}',
      )
      ..writeln()
      ..writeln('## 統計摘要')
      ..writeln()
      ..writeln('| 項目 | 數值 |')
      ..writeln('|---|---|')
      ..writeln('| 總處理題數 | $total |')
      ..writeln('| 通過（passed） | $passed |')
      ..writeln('| 攔截（flagged） | $flagged |')
      ..writeln('| 失敗（error） | $error |')
      ..writeln('| 預去重淘汰（dedup_rejected） | $dedup |')
      ..writeln('| 可疑率（(flagged+error)/evaluated） | ${rate.toStringAsFixed(2)}% |')
      ..writeln('| Token 用量（in / out） | $inputTok / $outputTok |')
      ..writeln('| 累計費用 | \$${cost.toStringAsFixed(4)} USD |')
      ..writeln();

    final questions = reportJson['questions'] as List<dynamic>? ?? const [];
    final passedList = questions
        .whereType<Map<String, dynamic>>()
        .where((q) => q['status'] == 'passed')
        .toList(growable: false);
    final rejectedList = questions
        .whereType<Map<String, dynamic>>()
        .where((q) => q['status'] != 'passed')
        .toList(growable: false);

    buf
      ..writeln('## 通過題目明細（共 ${passedList.length} 題）')
      ..writeln();

    if (passedList.isEmpty) {
      buf
        ..writeln('（本批無通過驗證之題目）')
        ..writeln();
    } else {
      for (final q in passedList) {
        final verdict = q['verdict'] as Map<String, dynamic>? ?? const {};
        final pass1Rationale =
            (verdict['pass1Rationale'] ?? q['explanationMd'] ?? '').toString();
        final pass2Rationale = (verdict['pass2Rationale'] ?? '').toString();
        final pass2Answer = (verdict['pass2Answer'] ?? '').toString();
        final pass2Model =
            (verdict['pass2Model'] ?? q['pass2Model'] ?? '').toString();
        final anchorQuote =
            (verdict['anchorQuote'] ?? q['anchorQuote'] ?? '').toString();

        buf
          ..writeln('### `${q['id']}`（${q['subject']} / ${q['tcteCode']}）')
          ..writeln()
          ..writeln('- **章節 / 知識點**：`${q['chapterId']}` / ${q['kpTitle']} (`${q['kpId']}`)')
          ..writeln(
            '- **模型（Pass 1 / Pass 2）**：`${q['pass1Model'] ?? '-'}` / `$pass2Model`',
          )
          ..writeln('- **雙趟答案**：Pass 1 = `${q['answer']}`｜Pass 2 = `$pass2Answer`｜agreed = `${verdict['agreed']}`')
          ..writeln()
          ..writeln('**題幹**')
          ..writeln()
          ..writeln(q['stemMd'])
          ..writeln()
          ..writeln('**選項**')
          ..writeln();
        for (final opt in q['options'] as List<dynamic>? ?? const []) {
          if (opt is Map) {
            buf.writeln('- (${opt['key']}) ${opt['textMd']}');
          }
        }
        buf
          ..writeln()
          ..writeln('**Pass 1 正解與解析**')
          ..writeln()
          ..writeln(pass1Rationale)
          ..writeln()
          ..writeln('**Pass 2 盲解理由**')
          ..writeln()
          ..writeln(pass2Rationale)
          ..writeln()
          ..writeln('**anchorQuote 原文對照**')
          ..writeln()
          ..writeln('> $anchorQuote')
          ..writeln()
          ..writeln('---')
          ..writeln();
      }
    }

    if (rejectedList.isNotEmpty) {
      buf
        ..writeln('## 未通過題目摘要（僅供稽核，未寫入發布檔）')
        ..writeln()
        ..writeln('| Task Key | 狀態 | 原因 / 說明 |')
        ..writeln('|---|---|---|');
      for (final q in rejectedList) {
        final verdict = q['verdict'] as Map<String, dynamic>?;
        final issues = (verdict?['structuralGate']?['issues'] as List<dynamic>?)
            ?.join('；');
        final reason = q['errorMessage'] ??
            issues ??
            (q['dedupMatchedId'] != null
                ? '與 ${q['dedupMatchedId']} 相似度過高 (${((q['dedupSimilarity'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)})'
                : 'Pass 2 不一致 (${verdict?['pass1Answer']} vs ${verdict?['pass2Answer']})');
        buf.writeln('| `${q['taskKey']}` | `${q['status']}` | $reason |');
      }
      buf.writeln();
    }

    return buf.toString();
  }
}
