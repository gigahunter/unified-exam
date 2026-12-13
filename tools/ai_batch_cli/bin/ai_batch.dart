/// UnifiedExam 批次 AI 補充題產線 CLI。
///
/// 驗證行為規格（雙趟生成、結構閘門、盲解校準的門檻與流程契約）見主 repo
/// `docs/ai-validation-spec.md`；閘門實作由共用套件
/// `packages/ai_question_validation`（與 App 同源）保證一致。
import 'dart:convert';
import 'dart:io';

import 'package:ai_batch_cli/ai_batch_cli.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first == '-h' || args.first == '--help') {
    _printRootUsage();
    return;
  }

  final subcommand = args.first;
  final rest = args.sublist(1);

  switch (subcommand) {
    case 'plan':
      await _runPlan(rest);
    case 'generate':
      await _runGenerate(rest);
    case 'report':
      await _runReport(rest);
    case 'ci-verify':
      await _runCiVerify(rest);
    default:
      stderr.writeln('錯誤：未知子命令 "$subcommand"（支援：plan, generate, report, ci-verify）。');
      _printRootUsage();
      exitCode = 2;
  }
}

Future<void> _runPlan(List<String> args) async {
  final parsed = _parseOptions(args);
  if (parsed.help) {
    _printPlanUsage();
    return;
  }
  if (parsed.parseError != null) {
    stderr.writeln('錯誤：${parsed.parseError}');
    exitCode = 2;
    return;
  }

  final repoRoot = Directory(parsed.values['repo-root'] ?? '.');
  if (!repoRoot.existsSync()) {
    stderr.writeln('錯誤：找不到 --repo-root 目錄：${repoRoot.path}');
    exitCode = 2;
    return;
  }

  final subject = parsed.values['subject']?.trim();
  if (subject != null) {
    try {
      BatchExporter.validateSubjectSlug(subject);
    } on ArgumentError catch (e) {
      stderr.writeln('錯誤：無效的 --subject（${e.message}）。');
      exitCode = 2;
      return;
    }
  }

  final maxRaw = parsed.values['max-questions'];
  int? maxQuestions;
  if (maxRaw != null) {
    maxQuestions = int.tryParse(maxRaw);
    if (maxQuestions == null || maxQuestions < 1) {
      stderr.writeln('錯誤：--max-questions 必須為正整數（收到：$maxRaw）。');
      exitCode = 2;
      return;
    }
  }

  final maxPerCodeRaw = parsed.values['max-per-code'];
  var maxPerCode = 3;
  if (maxPerCodeRaw != null) {
    final parsedMaxPerCode = int.tryParse(maxPerCodeRaw);
    if (parsedMaxPerCode == null || parsedMaxPerCode < 1) {
      stderr.writeln('錯誤：--max-per-code 必須為正整數（收到：$maxPerCodeRaw）。');
      exitCode = 2;
      return;
    }
    maxPerCode = parsedMaxPerCode;
  }

  final exclusionsPath = parsed.values['exclusions'];
  File? exclusionsFile;
  if (exclusionsPath != null) {
    final candidate = File(exclusionsPath);
    if (!candidate.existsSync()) {
      stderr.writeln('錯誤：找不到 --exclusions 設定檔：${candidate.path}');
      exitCode = 2;
      return;
    }
    exclusionsFile = candidate;
  }
  final planResult = CoveragePlanner.plan(
    repoRoot: repoRoot,
    exclusionsFile: exclusionsFile,
    subjectFilter: subject,
    chapterFilter: parsed.values['chapter'],
    maxQuestions: maxQuestions,
    maxPerCode: maxPerCode,
  );

  if (parsed.flags.contains('json')) {
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert({
        'totalTargets': planResult.targets.length,
        'excludedCountBySubject': planResult.excludedCountBySubject,
        'targets': planResult.targets.map((t) => t.toJson()).toList(),
      }),
    );
    return;
  }

  stdout.writeln('=== 課綱覆蓋缺口出題規劃（共 ${planResult.targets.length} 筆目標） ===');
  for (final entry in planResult.excludedCountBySubject.entries) {
    final total = planResult.totalCodesBySubject[entry.key] ?? 0;
    stdout.writeln(
      '科目 ${entry.key}：總碼數 $total，已依排除設定略過 ${entry.value} 碼',
    );
  }
  stdout.writeln('');
  for (var i = 0; i < planResult.targets.length; i++) {
    final t = planResult.targets[i];
    stdout.writeln(
      '${(i + 1).toString().padLeft(3)}. [${t.taskKey}] bucket=${t.gapBucket} '
      'existing=${t.existingCount} kp=${t.kpId} (${t.kpTitle})',
    );
  }
}

Future<void> _runGenerate(List<String> args) async {
  final parsed = _parseOptions(args);
  if (parsed.help) {
    _printGenerateUsage();
    return;
  }
  if (parsed.parseError != null) {
    stderr.writeln('錯誤：${parsed.parseError}');
    exitCode = 2;
    return;
  }

  final repoRoot = Directory(parsed.values['repo-root'] ?? '.');
  if (!repoRoot.existsSync()) {
    stderr.writeln('錯誤：找不到 --repo-root 目錄：${repoRoot.path}');
    exitCode = 2;
    return;
  }

  final now = DateTime.now().toUtc();
  final defaultBatchId =
      'batch-${BatchExporter.formatIsoDate(now).replaceAll('-', '')}-01';
  final batchId = (parsed.values['batch-id'] ?? defaultBatchId).trim();
  try {
    BatchExporter.validateBatchId(batchId);
    BatchExporter.sanitizeBatchToken(batchId);
  } on ArgumentError catch (e) {
    stderr.writeln('錯誤：無效的 --batch-id（${e.message}）。');
    exitCode = 2;
    return;
  }

  final subject = parsed.values['subject']?.trim();
  if (subject != null) {
    try {
      BatchExporter.validateSubjectSlug(subject);
    } on ArgumentError catch (e) {
      stderr.writeln('錯誤：無效的 --subject（${e.message}）。');
      exitCode = 2;
      return;
    }
  }

  final exclusionsPath = parsed.values['exclusions'];
  File? exclusionsFile;
  if (exclusionsPath != null) {
    final candidate = File(exclusionsPath);
    if (!candidate.existsSync()) {
      stderr.writeln('錯誤：找不到 --exclusions 設定檔：${candidate.path}');
      exitCode = 2;
      return;
    }
    exclusionsFile = candidate;
  }

  final concurrencyRaw = parsed.values['concurrency'] ?? '2';
  final concurrency = int.tryParse(concurrencyRaw);
  if (concurrency == null ||
      concurrency < 1 ||
      concurrency > BatchPipelineRunner.maxConcurrency) {
    stderr.writeln(
      '錯誤：--concurrency 必須介於 1 與 ${BatchPipelineRunner.maxConcurrency} 之間（收到：$concurrencyRaw）。',
    );
    exitCode = 2;
    return;
  }

  final maxQuestionsRaw = parsed.values['max-questions'] ?? '10';
  final maxQuestions = int.tryParse(maxQuestionsRaw);
  if (maxQuestions == null || maxQuestions < 1) {
    stderr.writeln('錯誤：--max-questions 必須為正整數（收到：$maxQuestionsRaw）。');
    exitCode = 2;
    return;
  }

  final maxPerCodeRaw = parsed.values['max-per-code'] ?? '3';
  final maxPerCode = int.tryParse(maxPerCodeRaw);
  if (maxPerCode == null || maxPerCode < 1) {
    stderr.writeln('錯誤：--max-per-code 必須為正整數（收到：$maxPerCodeRaw）。');
    exitCode = 2;
    return;
  }

  final maxCostRaw = parsed.values['max-cost-usd'] ?? '1.0';
  final maxCostUsd = double.tryParse(maxCostRaw);
  if (maxCostUsd == null || maxCostUsd < 0) {
    stderr.writeln('錯誤：--max-cost-usd 必須為非負數（收到：$maxCostRaw）。');
    exitCode = 2;
    return;
  }

  final inputPrice =
      double.tryParse(parsed.values['input-price-per-1m'] ?? '0.5') ?? 0.5;
  final outputPrice =
      double.tryParse(parsed.values['output-price-per-1m'] ?? '1.5') ?? 1.5;
  final dedupRaw = parsed.values['dedup-threshold'] ??
      QuestionDeduplicator.defaultThreshold.toString();
  final dedupThreshold = double.tryParse(dedupRaw);
  if (dedupThreshold == null || dedupThreshold < 0 || dedupThreshold > 1) {
    stderr.writeln('錯誤：--dedup-threshold 必須介於 0.0 與 1.0 之間（收到：$dedupRaw）。');
    exitCode = 2;
    return;
  }

  final protocol = (parsed.values['protocol'] ?? 'openai').trim().toLowerCase();
  if (protocol != 'openai' && protocol != 'anthropic') {
    stderr.writeln('錯誤：--protocol 僅支援 openai 或 anthropic（收到：$protocol）。');
    exitCode = 2;
    return;
  }

  final pass2Protocol =
      (parsed.values['pass2-protocol'] ?? protocol).trim().toLowerCase();
  if (pass2Protocol != 'openai' && pass2Protocol != 'anthropic') {
    stderr.writeln(
      '錯誤：--pass2-protocol 僅支援 openai 或 anthropic（收到：$pass2Protocol）。',
    );
    exitCode = 2;
    return;
  }

  final model = (parsed.values['model'] ??
          Platform.environment['AI_BATCH_MODEL'] ??
          '')
      .trim();
  if (model.isEmpty) {
    stderr.writeln('錯誤：必須透過 --model 或環境變數 AI_BATCH_MODEL 指定模型名稱。');
    exitCode = 2;
    return;
  }
  final envPass2Model = Platform.environment['AI_BATCH_PASS2_MODEL']?.trim();
  final cliPass2Model = parsed.values['pass2-model']?.trim();
  final pass2Model = (cliPass2Model != null && cliPass2Model.isNotEmpty)
      ? cliPass2Model
      : ((envPass2Model != null && envPass2Model.isNotEmpty)
          ? envPass2Model
          : model);

  final apiKey = LlmClient.resolveApiKey(protocol);
  final pass2ApiKey = LlmClient.resolveApiKey(pass2Protocol) ?? apiKey;
  if (apiKey == null || apiKey.isEmpty || pass2ApiKey == null || pass2ApiKey.isEmpty) {
    stderr.writeln(
      '錯誤：未偵測到 API 金鑰。請設定環境變數 AI_BATCH_API_KEY、OPENAI_API_KEY 或 ANTHROPIC_API_KEY。',
    );
    exitCode = 2;
    return;
  }

  final baseUrl = LlmClient.resolveBaseUrl(
    protocol,
    overrideUrl: parsed.values['base-url'],
  );
  final pass2BaseUrl = LlmClient.resolveBaseUrl(
    pass2Protocol,
    overrideUrl: parsed.values['pass2-base-url'] ?? parsed.values['base-url'],
  );

  final dryPublish = parsed.flags.contains('dry-publish');
  final resume = parsed.flags.contains('resume');
  final noRetryErrors = parsed.flags.contains('no-retry-errors');

  final checkpointFile = CheckpointStore.defaultFile(repoRoot, batchId);
  var initialRecords = <String, BatchQuestionRecord>{};
  if (resume) {
    try {
      final loaded = CheckpointStore.loadSync(
        checkpointFile,
        rewriteTruncatedTail: true,
      );
      initialRecords = loaded.recordsByTaskKey;
      if (initialRecords.isNotEmpty) {
        stdout.writeln(
          '自 checkpoint 載入 ${initialRecords.length} 筆記錄：${checkpointFile.path}',
        );
      }
    } on FormatException catch (e) {
      stderr.writeln('錯誤：無法從 checkpoint 續跑（${e.message}）。');
      exitCode = 2;
      return;
    }
  }

  final checkpointStore = await CheckpointStore.open(
    checkpointFile,
    append: resume,
  );
  final llmClient = LlmClient();
  try {
    final result = await BatchPipelineRunner.run(
      config: BatchGenerateConfig(
        repoRoot: repoRoot,
        batchId: batchId,
        protocol: protocol,
        baseUrl: baseUrl,
        apiKey: apiKey,
        model: model,
        pass2Protocol: pass2Protocol,
        pass2BaseUrl: pass2BaseUrl,
        pass2ApiKey: pass2ApiKey,
        pass2Model: pass2Model,
        subjectFilter: subject,
        chapterFilter: parsed.values['chapter'],
        exclusionsFile: exclusionsFile,
        concurrency: concurrency,
        maxQuestions: maxQuestions,
        maxPerCode: maxPerCode,
        maxCostUsd: maxCostUsd,
        inputPricePer1M: inputPrice,
        outputPricePer1M: outputPrice,
        dryPublish: dryPublish,
        retryErrors: !noRetryErrors,
        dedupThreshold: dedupThreshold,
      ),
      llmClient: llmClient,
      initialRecordsByTaskKey: initialRecords,
      onRecordCompleted: checkpointStore.append,
    );

    stdout.writeln('=== 批次生成完成：$batchId (token=${result.batchToken}) ===');
    stdout.writeln(
      '結果統計：passed=${result.passedCount}, flagged=${result.flaggedCount}, '
      'error=${result.errorCount}, dedup=${result.dedupRejectedCount}, '
      'suspiciousRate=${(result.suspiciousRate * 100).toStringAsFixed(2)}%',
    );
    stdout.writeln('報告輸出：${result.reportFile.path}');
    stdout.writeln('審題報告：${result.reviewFile.path}');
    if (dryPublish) {
      stdout.writeln('模式：dry-publish（已跳過寫入 data/questions/）');
    } else {
      for (final f in result.publishedFiles) {
        stdout.writeln('已更新發布檔：${f.path}');
      }
    }
  } finally {
    await checkpointStore.close();
    llmClient.close();
  }
}

Future<void> _runReport(List<String> args) async {
  final parsed = _parseOptions(args);
  if (parsed.help) {
    _printReportUsage();
    return;
  }
  if (parsed.parseError != null) {
    stderr.writeln('錯誤：${parsed.parseError}');
    exitCode = 2;
    return;
  }

  final repoRoot = Directory(parsed.values['repo-root'] ?? '.');
  final batchId = (parsed.values['batch-id'] ?? '').trim();
  if (batchId.isEmpty) {
    stderr.writeln('錯誤：report 子命令必須指定 --batch-id。');
    exitCode = 2;
    return;
  }
  try {
    BatchExporter.validateBatchId(batchId);
  } on ArgumentError catch (e) {
    stderr.writeln('錯誤：無效的 --batch-id（${e.message}）。');
    exitCode = 2;
    return;
  }

  final reportFile = File('${repoRoot.path}/data/ai-batches/$batchId/report.json');
  if (!reportFile.existsSync()) {
    stderr.writeln('錯誤：找不到批次報告 ${reportFile.path}');
    exitCode = 2;
    return;
  }

  final reportJson =
      jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic>;
  final reviewFile = File('${repoRoot.path}/data/ai-batches/$batchId/review.md');
  reviewFile.writeAsStringSync(BatchExporter.renderReviewMarkdown(reportJson));

  stdout.writeln('已重新產出審題報告：${reviewFile.path}');
  stdout.writeln(BatchPipelineRunner.renderSummaryText(reportJson));
}

Future<void> _runCiVerify(List<String> args) async {
  final parsed = _parseOptions(args);
  if (parsed.help) {
    _printCiVerifyUsage();
    return;
  }
  if (parsed.parseError != null) {
    stderr.writeln('錯誤：${parsed.parseError}');
    exitCode = 2;
    return;
  }

  final repoRoot = Directory(parsed.values['repo-root'] ?? '.');
  if (!repoRoot.existsSync()) {
    stderr.writeln('錯誤：找不到 --repo-root 目錄：${repoRoot.path}');
    exitCode = 2;
    return;
  }

  final maxRateRaw = parsed.values['max-suspicious-rate'] ??
      CiVerifier.defaultMaxSuspiciousRate.toString();
  final maxSuspiciousRate = double.tryParse(maxRateRaw);
  if (maxSuspiciousRate == null ||
      maxSuspiciousRate < 0.0 ||
      maxSuspiciousRate > 1.0) {
    stderr.writeln(
      '錯誤：--max-suspicious-rate 必須介於 0.0 與 1.0 之間（收到：$maxRateRaw）。',
    );
    exitCode = 2;
    return;
  }

  final result = CiVerifier.verify(
    repoRoot: repoRoot,
    maxSuspiciousRate: maxSuspiciousRate,
  );
  stdout.writeln(
    'CI Verify：檢查 ${result.publishedFileCount} 份發布題檔（${result.publishedQuestionCount} 題）'
    '與 ${result.reportCount} 份批次報告（門檻 <= ${(maxSuspiciousRate * 100).toStringAsFixed(1)}%）',
  );
  if (!result.passed) {
    for (final err in result.errors) {
      stderr.writeln('違規：$err');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('CI Verify 通過（0 違規）。');
}

({Map<String, String> values, Set<String> flags, bool help, String? parseError})
    _parseOptions(
  List<String> args,
) {
  final values = <String, String>{};
  final flags = <String>{};
  var help = false;
  String? parseError;

  const flagNames = {'json', 'dry-publish', 'resume', 'no-retry-errors'};

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '-h' || arg == '--help') {
      help = true;
      continue;
    }
    if (!arg.startsWith('--')) continue;
    final eqIdx = arg.indexOf('=');
    if (eqIdx != -1) {
      final key = arg.substring(2, eqIdx);
      final val = arg.substring(eqIdx + 1);
      if (flagNames.contains(key)) {
        parseError ??= '旗標選項 --$key 不可指定參數值。';
      } else if (val.isEmpty) {
        parseError ??= '選項 --$key 缺少參數值。';
      } else {
        values[key] = val;
      }
      continue;
    }
    final key = arg.substring(2);
    if (flagNames.contains(key)) {
      flags.add(key);
    } else if (i + 1 < args.length) {
      values[key] = args[++i];
    } else {
      parseError ??= '選項 --$key 缺少參數值。';
    }
  }

  return (values: values, flags: flags, help: help, parseError: parseError);
}

void _printRootUsage() {
  stdout.writeln('''
UnifiedExam 批次 AI 補充題產線 CLI

用法:
  dart run bin/ai_batch.dart <subcommand> [options]

子命令:
  plan        依課綱覆蓋缺口規劃目標知識點清單
  generate    執行雙趟生成、去重、結構閘門、盲解與匯出
  report      由 report.json 重新產出 review.md 與摘要
  ci-verify   執行 StructuralGate 與批次報告雙層 CI 檢核

執行 `dart run bin/ai_batch.dart <subcommand> --help` 查看各子命令選項。

驗證行為規格: 主 repo docs/ai-validation-spec.md（閘門實作由共用套件
packages/ai_question_validation 與 App 共用，行為一致）。
''');
}

void _printPlanUsage() {
  stdout.writeln('''
用法: dart run bin/ai_batch.dart plan [選項]

選項:
  --repo-root <path>        內容 repo 根目錄（預設 .）
  --subject <slug>          僅規劃單一科目
  --chapter <id[,id...]>    僅規劃指定章節（支援逗號分隔多章節）
  --max-questions <int>     最多規劃筆數
  --max-per-code <int>      單一課綱碼／章節缺口目標題數上限（預設 3）
  --exclusions <path>       課綱碼排除／降權設定檔路徑
  --json                    以 JSON 格式輸出規劃結果
  -h, --help                顯示說明
''');
}

void _printGenerateUsage() {
  stdout.writeln('''
用法: dart run bin/ai_batch.dart generate [選項]

選項:
  --repo-root <path>          內容 repo 根目錄（預設 .）
  --batch-id <id>             批次識別碼（預設 batch-YYYYMMDD-01）
  --subject <slug>            指定科目
  --chapter <id[,id...]>      指定章節（支援逗號分隔多章節）
  --protocol <openai|anthropic> Pass 1 協議（預設 openai）
  --model <name>              Pass 1 模型名稱（或設定 AI_BATCH_MODEL）
  --base-url <url>            Pass 1 API Base URL（或設定 AI_BATCH_BASE_URL）
  --pass2-protocol <name>     Pass 2 盲解協議（預設同 --protocol）
  --pass2-model <name>        Pass 2 盲解模型（或設定 AI_BATCH_PASS2_MODEL，預設同 --model）
  --pass2-base-url <url>      Pass 2 API Base URL（預設同 --base-url）
  --concurrency <1..3>        並發數（預設 2，硬上限 3，超過回傳 exit 2）
  --max-questions <int>       單批處理上限題數（預設 10）
  --max-per-code <int>        單一課綱碼／章節缺口目標題數上限（預設 3）
  --max-cost-usd <float>      單批花費上限 USD（預設 1.0）
  --input-price-per-1m <float>  每百萬輸入 token 單價 USD（預設 0.5）
  --output-price-per-1m <float> 每百萬輸出 token 單價 USD（預設 1.5）
  --dedup-threshold <float>   預去重 Jaccard 閾值（預設 0.72）
  --exclusions <path>         課綱碼排除設定檔路徑
  --dry-publish               僅產出 report.json/review.md 與 .runs/ 暫存，不寫入 data/questions/
  --resume                    自既有 JSONL checkpoint 續跑
  --no-retry-errors           續跑時不重試先前為 error 狀態之任務
  -h, --help                  顯示說明
''');
}

void _printReportUsage() {
  stdout.writeln('''
用法: dart run bin/ai_batch.dart report [選項]

選項:
  --repo-root <path>        內容 repo 根目錄（預設 .）
  --batch-id <id>           批次識別碼（必填）
  -h, --help                顯示說明
''');
}

void _printCiVerifyUsage() {
  stdout.writeln('''
用法: dart run bin/ai_batch.dart ci-verify [選項]

選項:
  --repo-root <path>             內容 repo 根目錄（預設 .）
  --max-suspicious-rate <float>  可疑率紅線（預設 0.25）
  -h, --help                     顯示說明
''');
}
