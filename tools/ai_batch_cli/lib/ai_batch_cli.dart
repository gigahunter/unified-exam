import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ai_question_validation/ai_question_validation.dart';

import 'src/coverage_planner.dart';
import 'src/dedup.dart';
import 'src/exporter.dart';
import 'src/llm_client.dart';
import 'src/prompt_builder.dart';

export 'src/checkpoint_store.dart';
export 'src/ci_verifier.dart';
export 'src/coverage_planner.dart';
export 'src/dedup.dart';
export 'src/exporter.dart';
export 'src/llm_client.dart';
export 'src/prompt_builder.dart';

typedef Pass1PromptBuilderFn = ({String systemPrompt, String userPrompt}) Function(
  GenerationTarget target,
  List<ExistingQuestionSample> subjectQuestions,
  List<String> generatedStemsForKp,
);

typedef PreDedupCheckFn = ({
  bool isDuplicate,
  double similarity,
  String? matchedId,
})? Function(
  String subject,
  String stemMd,
);

typedef RecordCompletedFn = Future<void> Function(BatchQuestionRecord record);

final class BatchGenerateConfig {
  const BatchGenerateConfig({
    required this.repoRoot,
    required this.batchId,
    required this.protocol,
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    required this.pass2Protocol,
    required this.pass2BaseUrl,
    required this.pass2ApiKey,
    required this.pass2Model,
    this.subjectFilter,
    this.chapterFilter,
    this.exclusionsFile,
    this.concurrency = 2,
    this.maxQuestions = 10,
    this.maxPerCode = 3,
    this.maxCostUsd = 1.0,
    this.inputPricePer1M = 0.5,
    this.outputPricePer1M = 1.5,
    this.dryPublish = false,
    this.retryErrors = true,
    this.dedupThreshold = 0.72,
    this.seedBase = 20261212,
  });

  final Directory repoRoot;
  final String batchId;
  final String protocol;
  final String baseUrl;
  final String apiKey;
  final String model;
  final String pass2Protocol;
  final String pass2BaseUrl;
  final String pass2ApiKey;
  final String pass2Model;
  final String? subjectFilter;
  final String? chapterFilter;
  final File? exclusionsFile;
  final int concurrency;
  final int maxQuestions;
  final int maxPerCode;
  final double maxCostUsd;
  final double inputPricePer1M;
  final double outputPricePer1M;
  final bool dryPublish;
  final bool retryErrors;
  final double dedupThreshold;
  final int seedBase;
}

abstract final class BatchSafetyChecks {
  static final RegExp _externalImageRegex = RegExp(
    r'!\[[^\]]*\]\(\s*https?://|<img\b[^>]*src\s*=\s*["\x27]?https?://',
    caseSensitive: false,
  );
  static final RegExp _rawUrlRegex = RegExp(
    r'https?://',
    caseSensitive: false,
  );

  static List<String> checkContentSafety(ValidationQuestionInput question) {
    final issues = <String>[];
    final fields = <String>[
      question.stemMd,
      question.explanationMd,
      ...question.options.map((o) => o.textMd),
    ];
    for (final text in fields) {
      if (text.contains(r'$$')) {
        issues.add('輸出含禁止的 \$\$ 數學定界符，請改用 \\(...\\)');
        break;
      }
    }
    for (final text in fields) {
      if (_externalImageRegex.hasMatch(text) || _rawUrlRegex.hasMatch(text)) {
        issues.add('輸出含外部圖片或未授權外部網址連結');
        break;
      }
    }
    return issues;
  }
}

final class BatchPipelineRunner {
  static const int maxConcurrency = ValidationSpecConstants.blindSolveMaxConcurrency;

  static double estimateSingleTaskCostUsd({
    required double inputPricePer1M,
    required double outputPricePer1M,
  }) {
    return LlmClient.computeCostUsd(
      inputTokens: 2400,
      outputTokens: 700,
      inputPricePer1M: inputPricePer1M,
      outputPricePer1M: outputPricePer1M,
    );
  }

  static Future<BatchExportResult> run({
    required BatchGenerateConfig config,
    required LlmClient llmClient,
    Pass1PromptBuilderFn? promptBuilder,
    PreDedupCheckFn? preDedupCheck,
    void Function(String subject, String id, String stemMd)? onRegisterDedupStem,
    Map<String, BatchQuestionRecord> initialRecordsByTaskKey = const {},
    RecordCompletedFn? onRecordCompleted,
  }) async {
    if (config.concurrency < 1 || config.concurrency > maxConcurrency) {
      throw RangeError.range(
        config.concurrency,
        1,
        maxConcurrency,
        'concurrency',
        '並發數上限為 $maxConcurrency',
      );
    }
    BatchExporter.validateBatchId(config.batchId);
    final batchToken = BatchExporter.sanitizeBatchToken(config.batchId);
    if (config.subjectFilter != null) {
      BatchExporter.validateSubjectSlug(config.subjectFilter!);
    }

    final planResult = CoveragePlanner.plan(
      repoRoot: config.repoRoot,
      exclusionsFile: config.exclusionsFile,
      subjectFilter: config.subjectFilter,
      chapterFilter: config.chapterFilter,
      maxQuestions: config.maxQuestions,
      maxPerCode: config.maxPerCode,
      excludeBatchToken:
          initialRecordsByTaskKey.isNotEmpty ? batchToken : null,
    );

    final recordsByTaskKey = <String, BatchQuestionRecord>{};
    var attemptedCount = 0;
    var spentCostUsd = 0.0;
    var reservedCostUsd = 0.0;

    final pendingTargets = <GenerationTarget>[];
    final generatedStemsByKp = <String, List<String>>{};
    final dedupCorpus = DedupCorpus();
    for (final entry in planResult.existingQuestionsBySubject.entries) {
      dedupCorpus.addExistingSamples(entry.key, entry.value);
    }

    final priorErrorRecords = <String, BatchQuestionRecord>{};
    for (final entry in initialRecordsByTaskKey.entries) {
      final r = entry.value;
      if (!config.retryErrors || r.status != BatchOutcomeStatus.error) {
        recordsByTaskKey[entry.key] = r;
        attemptedCount++;
        spentCostUsd += r.costUsd;
        if (r.stemMd.isNotEmpty) {
          generatedStemsByKp.putIfAbsent(r.kpId, () => []).add(r.stemMd);
          dedupCorpus.addStem(r.subject, r.taskKey, r.stemMd);
          onRegisterDedupStem?.call(r.subject, r.taskKey, r.stemMd);
        }
      } else {
        priorErrorRecords[entry.key] = r;
        spentCostUsd += r.costUsd;
      }
    }

    for (final target in planResult.targets) {
      if (!recordsByTaskKey.containsKey(target.taskKey)) {
        pendingTargets.add(target);
      }
    }

    final estimatedTaskCost = estimateSingleTaskCostUsd(
      inputPricePer1M: config.inputPricePer1M,
      outputPricePer1M: config.outputPricePer1M,
    );

    var cursor = 0;
    var writeChain = Future<void>.value();

    Future<void> appendRecord(BatchQuestionRecord record) {
      final next = writeChain.then((_) async {
        final priorError = priorErrorRecords.remove(record.taskKey);
        final accumulated = priorError == null
            ? record
            : BatchQuestionRecord(
                taskKey: record.taskKey,
                subject: record.subject,
                tcteCode: record.tcteCode,
                chapterId: record.chapterId,
                kpId: record.kpId,
                kpTitle: record.kpTitle,
                status: record.status,
                stemMd: record.stemMd,
                options: record.options,
                answer: record.answer,
                explanationMd: record.explanationMd,
                anchorQuote: record.anchorQuote,
                verdict: record.verdict,
                pass1Model: record.pass1Model,
                pass2Model: record.pass2Model,
                inputTokens: record.inputTokens + priorError.inputTokens,
                outputTokens: record.outputTokens + priorError.outputTokens,
                costUsd: record.costUsd + priorError.costUsd,
                dedupSimilarity: record.dedupSimilarity,
                dedupMatchedId: record.dedupMatchedId,
                errorMessage: record.errorMessage,
                publishedId: record.publishedId,
              );
        recordsByTaskKey[accumulated.taskKey] = accumulated;
        if (onRecordCompleted != null) {
          await onRecordCompleted(accumulated);
        }
      });
      writeChain = next.catchError((_) {});
      return next;
    }

    Future<void> persistRecord(BatchQuestionRecord record) async {
      try {
        await appendRecord(record);
      } catch (e) {
        stderr.writeln('警告：寫入任務記錄失敗（${record.taskKey}）：$e');
      }
    }

    Future<void> workerLoop(int workerIndex) async {
      while (true) {
        if (cursor >= pendingTargets.length) return;
        if (attemptedCount >= config.maxQuestions) return;
        if (config.maxCostUsd <= 0 ||
            spentCostUsd + reservedCostUsd + estimatedTaskCost >
                config.maxCostUsd) {
          return;
        }

        final target = pendingTargets[cursor++];
        attemptedCount++;
        reservedCostUsd += estimatedTaskCost;

        var actualCost = 0.0;
        try {
          final subjectQuestions =
              planResult.existingQuestionsBySubject[target.subject] ?? const [];
          final kpStems = List<String>.unmodifiable(
            generatedStemsByKp[target.kpId] ?? const [],
          );
          final promptPair = promptBuilder != null
              ? promptBuilder(target, subjectQuestions, kpStems)
              : BatchPromptBuilder.buildPass1Prompt(
                  target: target,
                  subjectQuestions: subjectQuestions,
                  batchGeneratedStems: kpStems,
                );

          final gen = await llmClient.generateQuestion(
            protocol: config.protocol,
            baseUrl: config.baseUrl,
            apiKey: config.apiKey,
            model: config.model,
            systemPrompt: promptPair.systemPrompt,
            userPrompt: promptPair.userPrompt,
          );

          var inputTokens = gen.inputTokens;
          var outputTokens = gen.outputTokens;
          final pass1Model = gen.resolvedModelVersion ?? config.model;

          if (!gen.succeeded || gen.stemMd == null || gen.answer == null) {
            actualCost = LlmClient.computeCostUsd(
              inputTokens: inputTokens,
              outputTokens: outputTokens,
              inputPricePer1M: config.inputPricePer1M,
              outputPricePer1M: config.outputPricePer1M,
            );
            await persistRecord(
              BatchQuestionRecord(
                taskKey: target.taskKey,
                subject: target.subject,
                tcteCode: target.tcteCode,
                chapterId: target.chapterId,
                kpId: target.kpId,
                kpTitle: target.kpTitle,
                status: BatchOutcomeStatus.error,
                pass1Model: pass1Model,
                pass2Model: config.pass2Model,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                costUsd: actualCost,
                errorMessage: gen.errorSummary ?? 'Pass 1 生成失敗',
              ),
            );
            continue;
          }

          final stemMd = gen.stemMd!;
          final options = gen.options;
          final answer = gen.answer!;
          final explanationMd = gen.explanationMd ?? '';
          final anchorQuote = gen.anchorQuote;

          final dup = preDedupCheck != null
              ? preDedupCheck(target.subject, stemMd)
              : (() {
                  final match = dedupCorpus.check(
                    target.subject,
                    stemMd,
                    threshold: config.dedupThreshold,
                  );
                  return (
                    isDuplicate: match.isDuplicate,
                    similarity: match.maxSimilarity,
                    matchedId: match.matchedId,
                  );
                })();
          if (dup != null && dup.isDuplicate) {
            actualCost = LlmClient.computeCostUsd(
              inputTokens: inputTokens,
              outputTokens: outputTokens,
              inputPricePer1M: config.inputPricePer1M,
              outputPricePer1M: config.outputPricePer1M,
            );
            await persistRecord(
              BatchQuestionRecord(
                taskKey: target.taskKey,
                subject: target.subject,
                tcteCode: target.tcteCode,
                chapterId: target.chapterId,
                kpId: target.kpId,
                kpTitle: target.kpTitle,
                status: BatchOutcomeStatus.dedupRejected,
                stemMd: stemMd,
                options: options,
                answer: answer,
                explanationMd: explanationMd,
                anchorQuote: anchorQuote,
                pass1Model: pass1Model,
                pass2Model: config.pass2Model,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                costUsd: actualCost,
                dedupSimilarity: dup.similarity,
                dedupMatchedId: dup.matchedId,
              ),
            );
            continue;
          }

          generatedStemsByKp.putIfAbsent(target.kpId, () => []).add(stemMd);
          dedupCorpus.addStem(target.subject, target.taskKey, stemMd);
          onRegisterDedupStem?.call(target.subject, target.taskKey, stemMd);

          final questionInput = ValidationQuestionInput(
            stemMd: stemMd,
            options: options,
            answer: answer,
            explanationMd: explanationMd,
            anchorQuote: anchorQuote,
          );

          final gate = StructuralGate.evaluate(
            questionInput,
            groundingSegments: target.chapterGroundingSegments,
            hasGrounding: target.chapterGroundingSegments.isNotEmpty,
          );
          final safetyIssues = BatchSafetyChecks.checkContentSafety(questionInput);
          final effectiveGate = safetyIssues.isEmpty
              ? gate
              : StructuralGateResult(
                  passed: false,
                  issues: [
                    ...gate.issues,
                    for (final msg in safetyIssues)
                      StructuralGateIssue(
                        code: StructuralIssueCode.invalidOptionSet,
                        message: '內容安全違規：$msg',
                      ),
                  ],
                );

          final validatedAtIso = DateTime.now().toUtc().toIso8601String();
          if (!effectiveGate.passed) {
            final outcome = AnswerComparator.resolve(
              question: questionInput,
              structuralGate: effectiveGate,
              validatedAtIso: validatedAtIso,
            );
            actualCost = LlmClient.computeCostUsd(
              inputTokens: inputTokens,
              outputTokens: outputTokens,
              inputPricePer1M: config.inputPricePer1M,
              outputPricePer1M: config.outputPricePer1M,
            );
            await persistRecord(
              BatchQuestionRecord(
                taskKey: target.taskKey,
                subject: target.subject,
                tcteCode: target.tcteCode,
                chapterId: target.chapterId,
                kpId: target.kpId,
                kpTitle: target.kpTitle,
                status: BatchOutcomeStatus.flagged,
                stemMd: stemMd,
                options: options,
                answer: answer,
                explanationMd: explanationMd,
                anchorQuote: anchorQuote,
                verdict: outcome.verdict,
                pass1Model: pass1Model,
                pass2Model: config.pass2Model,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                costUsd: actualCost,
              ),
            );
            continue;
          }

          final shuffleResult = OptionShuffler.shuffle(
            options,
            random: Random(config.seedBase + target.taskKey.hashCode),
          );
          final chapterContext = target.chapterGroundingSegments.join('\n\n');
          final blindPrompt = BlindSolvePromptBuilder.build(
            stemMd: stemMd,
            options: shuffleResult.shuffledOptions,
            chapterContextText: chapterContext.isEmpty ? null : chapterContext,
          );

          final pass2 = await llmClient.blindSolve(
            protocol: config.pass2Protocol,
            baseUrl: config.pass2BaseUrl,
            apiKey: config.pass2ApiKey,
            model: config.pass2Model,
            prompt: blindPrompt,
          );

          inputTokens += pass2.inputTokens;
          outputTokens += pass2.outputTokens;
          actualCost = LlmClient.computeCostUsd(
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            inputPricePer1M: config.inputPricePer1M,
            outputPricePer1M: config.outputPricePer1M,
          );

          final mappedAnswer = pass2.succeeded
              ? shuffleResult.mapBackToOriginal(pass2.rawAnswer)
              : null;
          final resolvedPass2Model =
              pass2.resolvedModelVersion ?? config.pass2Model;

          final outcome = AnswerComparator.resolve(
            question: questionInput,
            structuralGate: effectiveGate,
            validatedAtIso: DateTime.now().toUtc().toIso8601String(),
            pass2Attempt: BlindSolveAttemptResult(
              succeeded: pass2.succeeded && mappedAnswer != null,
              mappedAnswer: mappedAnswer,
              rationale: pass2.rationale,
              modelName: resolvedPass2Model,
              errorSummary: pass2.errorSummary,
            ),
          );

          final recordStatus = switch (outcome.status) {
            AiQuestionValidationStatus.passed => BatchOutcomeStatus.passed,
            AiQuestionValidationStatus.flagged ||
            AiQuestionValidationStatus.unverified =>
              BatchOutcomeStatus.flagged,
            AiQuestionValidationStatus.error => BatchOutcomeStatus.error,
          };

          await persistRecord(
            BatchQuestionRecord(
              taskKey: target.taskKey,
              subject: target.subject,
              tcteCode: target.tcteCode,
              chapterId: target.chapterId,
              kpId: target.kpId,
              kpTitle: target.kpTitle,
              status: recordStatus,
              stemMd: stemMd,
              options: options,
              answer: answer,
              explanationMd: explanationMd,
              anchorQuote: anchorQuote,
              verdict: outcome.verdict,
              pass1Model: pass1Model,
              pass2Model: resolvedPass2Model,
              inputTokens: inputTokens,
              outputTokens: outputTokens,
              costUsd: actualCost,
              errorMessage:
                  recordStatus == BatchOutcomeStatus.error ? pass2.errorSummary : null,
            ),
          );
        } finally {
          reservedCostUsd -= estimatedTaskCost;
          spentCostUsd += actualCost;
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < config.concurrency; i++) workerLoop(i),
    ]);
    await writeChain;

    for (final entry in priorErrorRecords.entries) {
      recordsByTaskKey.putIfAbsent(entry.key, () => entry.value);
    }

    return BatchExporter.export(
      repoRoot: config.repoRoot,
      batchId: config.batchId,
      records: recordsByTaskKey.values.toList(growable: false),
      dryPublish: config.dryPublish,
      curriculumIndexVersionBySubject: planResult.curriculumIndexVersionBySubject,
    );
  }

  static String renderSummaryText(Map<String, dynamic> reportJson) {
    return const JsonEncoder.withIndent('  ').convert(reportJson['summary']);
  }
}
