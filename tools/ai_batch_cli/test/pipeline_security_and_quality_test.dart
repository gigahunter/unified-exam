import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_batch_cli/ai_batch_cli.dart';
import 'package:ai_question_validation/ai_question_validation.dart';
import 'package:test/test.dart';

Directory _createTestRepo(
  Directory root, {
  required List<String> codes,
  Map<String, List<Map<String, dynamic>>>? existingFilesByName,
}) {
  Directory('${root.path}/data/curriculum-index').createSync(recursive: true);
  Directory('${root.path}/data/curriculum').createSync(recursive: true);
  Directory('${root.path}/data/questions/ba-prof-1').createSync(recursive: true);

  File('${root.path}/data/subjects.json').writeAsStringSync(
    jsonEncode({
      'subjects': [
        {'slug': 'ba-prof-1', 'name': '商業概論'},
      ],
    }),
  );

  final entries = <Map<String, dynamic>>[];
  final kps = <Map<String, dynamic>>[];
  for (var i = 0; i < codes.length; i++) {
    final code = codes[i];
    final idx = i + 1;
    entries.add({
      'code': code,
      'officialText': '商業基本概念單元條目 $idx',
      'hierarchyPath': ['商業概論', '單元$idx'],
    });
    kps.add({
      'id': 'ba-prof-1-ch01-kp0$idx',
      'title': '知識點 $idx',
      'contentMd': '這是知識點 $idx 的核心內文說明，涵蓋商業經營、顧客價值創造、風險控管與企業永續發展策略分析。',
      'tcteCodes': [code],
    });
  }

  File('${root.path}/data/curriculum-index/ba-prof-1.json').writeAsStringSync(
    jsonEncode({
      'curriculumGeneration': '108',
      'provenance': {'retrievedAt': '2026-12-01'},
      'entries': entries,
    }),
  );

  File('${root.path}/data/curriculum/ba-prof-1.json').writeAsStringSync(
    jsonEncode({
      'subject': 'ba-prof-1',
      'chapters': [
        {
          'id': 'ba-prof-1-ch01',
          'title': '商業導論',
          'summaryMd': '本章節介紹商業本質、企業社會責任與利害關係人管理。',
          'knowledgePoints': kps,
        },
      ],
    }),
  );

  if (existingFilesByName != null) {
    for (final entry in existingFilesByName.entries) {
      final fileName = entry.key;
      final isAi = fileName.startsWith('ai-');
      final year = isAi
          ? 900
          : int.tryParse(fileName.replaceAll('.json', '')) ?? 114;
      File('${root.path}/data/questions/ba-prof-1/$fileName').writeAsStringSync(
        jsonEncode({
          'schemaVersion': 1,
          'subject': 'ba-prof-1',
          'year': year,
          'source': isAi ? 'ai_generated' : 'official',
          'questions': entry.value,
        }),
      );
    }
  }

  return root;
}

Map<String, dynamic> _makeQuestionJson({
  required String id,
  required int year,
  required String code,
  String stemSuffix = '',
}) {
  return {
    'id': id,
    'subject': 'ba-prof-1',
    'year': year,
    'questionNumber': 1,
    'type': 'single_choice',
    'chapterId': 'ba-prof-1-ch01',
    'topicTags': ['ba-prof-1-ch01-kp01'],
    'tcteLearningCodes': [code],
    'stemMd': '歷屆與補充範例題幹 ($id) $stemSuffix',
    'options': [
      {'key': 'A', 'textMd': '選項 A'},
      {'key': 'B', 'textMd': '選項 B'},
      {'key': 'C', 'textMd': '選項 C'},
      {'key': 'D', 'textMd': '選項 D'},
    ],
    'answer': 'A',
    'explanationMd': '解析內容。',
  };
}

void main() {
  group('Pipeline security and quality regression tests', () {
    test('CR-02: selectFewShotQuestions strictly excludes ai_generated, ai- prefix, and year >= 900', () {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_cr02_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      const code = '商管-專-商概-A-1';
      _createTestRepo(
        tempDir,
        codes: [code],
        existingFilesByName: {
          'ai-supplement.json': [
            _makeQuestionJson(
              id: 'ai-ba-prof-1-batch01-1',
              year: 900,
              code: code,
            ),
            _makeQuestionJson(
              id: 'ai-ba-prof-1-batch01-2',
              year: 901,
              code: code,
            ),
          ],
          '114.json': [
            _makeQuestionJson(
              id: 'ba-prof-1-114-1',
              year: 114,
              code: code,
            ),
          ],
          '113.json': [
            _makeQuestionJson(
              id: 'ba-prof-1-113-1',
              year: 113,
              code: code,
            ),
          ],
        },
      );

      final planResult = CoveragePlanner.plan(
        repoRoot: tempDir,
        subjectFilter: 'ba-prof-1',
        maxQuestions: 1,
        maxPerCode: 5,
      );
      expect(planResult.targets, hasLength(1));

      final samples = planResult.existingQuestionsBySubject['ba-prof-1']!;
      expect(samples.any((s) => s.source == 'ai_generated'), isTrue);
      expect(samples.any((s) => s.source == 'official'), isTrue);

      final selected = BatchPromptBuilder.selectFewShotQuestions(
        planResult.targets.first,
        samples,
        limit: 4,
      );
      expect(selected.map((q) => q.id).toList(), [
        'ba-prof-1-114-1',
        'ba-prof-1-113-1',
      ]);
      expect(
        selected.every(
          (q) =>
              q.source != 'ai_generated' &&
              !q.id.startsWith('ai-') &&
              q.year < BatchExporter.aiSupplementYear,
        ),
        isTrue,
      );

      final onlyAi = samples
          .where((s) => s.id.startsWith('ai-'))
          .toList(growable: false);
      expect(
        BatchPromptBuilder.selectFewShotQuestions(
          planResult.targets.first,
          onlyAi,
        ),
        isEmpty,
      );

      final spoofedOfficialSource = [
        ExistingQuestionSample(
          id: 'ai-ba-prof-1-spoof-1',
          subject: 'ba-prof-1',
          year: 114,
          source: 'official',
          type: 'single_choice',
          chapterId: 'ba-prof-1-ch01',
          topicTags: const ['ba-prof-1-ch01-kp01'],
          tcteLearningCodes: const [code],
          stemMd: '偽裝成 official 的 ai- 題目',
          options: const [
            ValidationOptionInput(key: 'A', textMd: 'A'),
            ValidationOptionInput(key: 'B', textMd: 'B'),
            ValidationOptionInput(key: 'C', textMd: 'C'),
            ValidationOptionInput(key: 'D', textMd: 'D'),
          ],
          answer: 'A',
          explanationMd: '解析',
        ),
        ExistingQuestionSample(
          id: 'legacy-year900-1',
          subject: 'ba-prof-1',
          year: 900,
          source: 'official',
          type: 'single_choice',
          chapterId: 'ba-prof-1-ch01',
          topicTags: const ['ba-prof-1-ch01-kp01'],
          tcteLearningCodes: const [code],
          stemMd: 'year 900 題目',
          options: const [
            ValidationOptionInput(key: 'A', textMd: 'A'),
            ValidationOptionInput(key: 'B', textMd: 'B'),
            ValidationOptionInput(key: 'C', textMd: 'C'),
            ValidationOptionInput(key: 'D', textMd: 'D'),
          ],
          answer: 'A',
          explanationMd: '解析',
        ),
      ];
      expect(
        BatchPromptBuilder.selectFewShotQuestions(
          planResult.targets.first,
          spoofedOfficialSource,
        ),
        isEmpty,
      );
    });

    test('CR-03 & IN-02: rejects path traversal batchId/subject, missing --exclusions, and trailing missing option values', () async {
      final parentDir = Directory.systemTemp.createTempSync('ai_batch_cr03_');
      addTearDown(() => parentDir.deleteSync(recursive: true));
      final repoDir = Directory('${parentDir.path}/repo')..createSync();
      _createTestRepo(repoDir, codes: ['商管-專-商概-A-1']);

      expect(() => BatchExporter.validateBatchId('../../escape1'), throwsArgumentError);
      expect(() => BatchExporter.validateBatchId('a..b'), throwsArgumentError);
      expect(() => BatchExporter.validateBatchId('-leading'), throwsArgumentError);
      expect(() => BatchExporter.validateSubjectSlug('../bad'), throwsArgumentError);
      expect(() => BatchExporter.validateSubjectSlug('BadSlug'), throwsArgumentError);
      expect(
        () => CheckpointStore.defaultFile(repoDir, '../../escape1'),
        throwsArgumentError,
      );
      expect(
        () => BatchExporter.export(
          repoRoot: repoDir,
          batchId: '../../escape1',
          records: const [],
          dryPublish: true,
          curriculumIndexVersionBySubject: const {},
        ),
        throwsArgumentError,
      );

      final genBadBatch = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          repoDir.path,
          '--batch-id',
          '../../escape1',
          '--model',
          'mock-model',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-unused'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(genBadBatch.exitCode, 2);
      expect(Directory('${parentDir.path}/escape1').existsSync(), isFalse);
      expect(File('${parentDir.path}/escape1/report.json').existsSync(), isFalse);

      final reportBadBatch = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'report',
          '--repo-root',
          repoDir.path,
          '--batch-id',
          '../../escape1',
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(reportBadBatch.exitCode, 2);

      final planBadSubject = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'plan',
          '--repo-root',
          repoDir.path,
          '--subject',
          '../bad',
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(planBadSubject.exitCode, 2);

      final genBadSubject = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          repoDir.path,
          '--batch-id',
          'valid-batch-01',
          '--subject',
          '../bad',
          '--model',
          'mock-model',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-unused'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(genBadSubject.exitCode, 2);

      final missingExclusionsPlan = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'plan',
          '--repo-root',
          repoDir.path,
          '--exclusions',
          '${repoDir.path}/nonexistent_exclusions.json',
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(missingExclusionsPlan.exitCode, 2);
      expect(missingExclusionsPlan.stderr.toString(), contains('--exclusions'));

      final missingExclusionsGen = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          repoDir.path,
          '--batch-id',
          'valid-batch-01',
          '--model',
          'mock-model',
          '--exclusions',
          '${repoDir.path}/nonexistent_exclusions.json',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-unused'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(missingExclusionsGen.exitCode, 2);

      final trailingMissingVal = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'plan',
          '--repo-root',
          repoDir.path,
          '--subject',
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(trailingMissingVal.exitCode, 2);
      expect(trailingMissingVal.stderr.toString(), contains('缺少參數值'));

      final emptyEqVal = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'plan',
          '--repo-root',
          repoDir.path,
          '--subject=',
        ],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(emptyEqVal.exitCode, 2);
    });

    test('WR-01: CoveragePlanner fills 0-count gap code to 2 before advancing 2-count code', () {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_wr01_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      const codeZero = '商管-專-商概-A-1';
      const codeTwo = '商管-專-商概-A-2';
      _createTestRepo(
        tempDir,
        codes: [codeZero, codeTwo],
        existingFilesByName: {
          '114.json': [
            _makeQuestionJson(id: 'ba-prof-1-114-1', year: 114, code: codeTwo),
            _makeQuestionJson(id: 'ba-prof-1-114-2', year: 114, code: codeTwo),
          ],
        },
      );

      final plan = CoveragePlanner.plan(
        repoRoot: tempDir,
        subjectFilter: 'ba-prof-1',
        maxQuestions: 2,
        maxPerCode: 3,
      );
      expect(plan.targets.map((t) => t.tcteCode).toList(), [codeZero, codeZero]);
      expect(plan.targets.map((t) => t.slotIndex).toList(), [0, 1]);
    });

    test('WR-02 & WR-03: LlmClient retries TimeoutException and parses direct JSON containing code fences', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var attempt = 0;
      server.listen((req) async {
        await utf8.decoder.bind(req).join();
        attempt++;
        if (attempt == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 280));
          try {
            req.response.statusCode = 200;
            await req.response.close();
          } catch (_) {}
          return;
        }

        const codeFenceStem = '請閱讀以下程式片段並回答問題：\n```python\nx = 1\nprint(x)\n```\n試問輸出結果為何？';
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'model': 'mock-timeout-fence',
            'usage': {'prompt_tokens': 120, 'completion_tokens': 60},
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'stemMd': codeFenceStem,
                    'options': [
                      {'key': 'A', 'textMd': '1'},
                      {'key': 'B', 'textMd': '2'},
                      {'key': 'C', 'textMd': '0'},
                      {'key': 'D', 'textMd': '錯誤'},
                    ],
                    'answer': 'A',
                    'explanationMd': '變數 x 指定為 1，故印出 1，選 A。',
                    'anchorQuote': '這是知識點 1 的核心內文說明',
                  }),
                },
              },
            ],
          }),
        );
        await req.response.close();
      });

      final client = LlmClient(
        requestTimeout: const Duration(milliseconds: 100),
        connectionTimeout: const Duration(milliseconds: 100),
        sleep: (_) async {},
      );
      addTearDown(() => client.close(force: true));

      final baseUrl = 'http://${server.address.address}:${server.port}/v1';
      final gen = await client.generateQuestion(
        protocol: 'openai',
        baseUrl: baseUrl,
        apiKey: 'sk-test-unused',
        model: 'mock-timeout-fence',
        systemPrompt: 'sys',
        userPrompt: 'usr',
      );
      expect(attempt, 2);
      expect(gen.succeeded, isTrue, reason: gen.errorSummary);
      expect(gen.stemMd, contains('```python'));
      expect(gen.answer, 'A');

      final timeoutServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => timeoutServer.close(force: true));
      timeoutServer.listen((req) async {
        await utf8.decoder.bind(req).join();
        await Future<void>.delayed(const Duration(milliseconds: 220));
        try {
          await req.response.close();
        } catch (_) {}
      });

      final exhaustedClient = LlmClient(
        requestTimeout: const Duration(milliseconds: 60),
        connectionTimeout: const Duration(milliseconds: 60),
        sleep: (_) async {},
      );
      addTearDown(() => exhaustedClient.close(force: true));
      final failRes = await exhaustedClient.generateQuestion(
        protocol: 'openai',
        baseUrl: 'http://${timeoutServer.address.address}:${timeoutServer.port}/v1',
        apiKey: 'sk-test-unused',
        model: 'mock',
        systemPrompt: 'sys',
        userPrompt: 'usr',
      );
      expect(failRes.succeeded, isFalse);
      expect(failRes.errorSummary, contains('HTTP 請求逾時'));
    });

    test('WR-04, IN-01, WR-05 & IN-04: writeChain isolation, resume cost accumulation, flagged downgrade, batchToken collision, and atomic checkpoint', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_wr04_05_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      const code1 = '商管-專-商概-A-1';
      const code2 = '商管-專-商概-A-2';
      _createTestRepo(tempDir, codes: [code1, code2]);

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var pass1Seq = 0;
      server.listen((req) async {
        final body = await utf8.decoder.bind(req).join();
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final messages = decoded['messages'] as List<dynamic>;
        final systemMsg = (messages.first as Map)['content'].toString();
        final userMsg = (messages.last as Map)['content'].toString();
        final isPass2 = systemMsg.contains('獨立解題專家') ||
            userMsg.contains('[待解測驗資料]');

        var matchedKey = 'A';
        if (isPass2) {
          for (final m in RegExp(r'^([A-D])\.\s*(.+)$', multiLine: true)
              .allMatches(userMsg)) {
            if ((m.group(2) ?? '').contains('正確策略')) {
              matchedKey = m.group(1)!;
              break;
            }
          }
        } else {
          pass1Seq++;
        }

        final payload = isPass2
            ? {'answer': matchedKey, 'rationale': '正確策略符合課綱定義。'}
            : {
                'stemMd': pass1Seq == 1
                    ? '企業在進行顧客價值管理與組織文化調整時，應優先建立何種管理機制？'
                    : '供應鏈數位轉型導入雲端協同平台後，對跨部門風險控管的主要助益為何？',
                'options': [
                  {'key': 'A', 'textMd': '正確策略：強化利害關係人與風險控管 ($pass1Seq)'},
                  {'key': 'B', 'textMd': '忽略組織內外部稽核制度 ($pass1Seq)'},
                  {'key': 'C', 'textMd': '停止蒐集市場與顧客回饋 ($pass1Seq)'},
                  {'key': 'D', 'textMd': '排除跨部門溝通協調機制 ($pass1Seq)'},
                ],
                'answer': 'A',
                'explanationMd': '依知識點內文說明應強化風險控管與顧客價值創造，故選 A。',
                'anchorQuote': pass1Seq == 1
                    ? '這是知識點 1 的核心內文說明，涵蓋商業經營、顧客價值創造、風險控管與企業永續發展策略分析。'
                    : '這是知識點 2 的核心內文說明，涵蓋商業經營、顧客價值創造、風險控管與企業永續發展策略分析。',
              };

        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'model': 'mock-model',
            'usage': {'prompt_tokens': 1000, 'completion_tokens': 500},
            'choices': [
              {
                'message': {'content': jsonEncode(payload)},
              },
            ],
          }),
        );
        await req.response.close();
      });

      final client = LlmClient();
      addTearDown(() => client.close(force: true));
      final baseUrl = 'http://${server.address.address}:${server.port}/v1';

      var callbackCalls = 0;
      final completedKeys = <String>[];
      final priorError = BatchQuestionRecord(
        taskKey: 'ba-prof-1:$code1:0',
        subject: 'ba-prof-1',
        tcteCode: code1,
        chapterId: 'ba-prof-1-ch01',
        kpId: 'ba-prof-1-ch01-kp01',
        kpTitle: '知識點 1',
        status: BatchOutcomeStatus.error,
        inputTokens: 300,
        outputTokens: 100,
        costUsd: 0.25,
        errorMessage: 'prior timeout',
      );

      final exportResult = await BatchPipelineRunner.run(
        config: BatchGenerateConfig(
          repoRoot: tempDir,
          batchId: 'batch-01',
          protocol: 'openai',
          baseUrl: baseUrl,
          apiKey: 'sk-test',
          model: 'mock-model',
          pass2Protocol: 'openai',
          pass2BaseUrl: baseUrl,
          pass2ApiKey: 'sk-test',
          pass2Model: 'mock-model',
          concurrency: 1,
          maxQuestions: 2,
          maxCostUsd: 10.0,
          inputPricePer1M: 100.0,
          outputPricePer1M: 200.0,
          dryPublish: false,
          retryErrors: true,
        ),
        llmClient: client,
        initialRecordsByTaskKey: {priorError.taskKey: priorError},
        onRecordCompleted: (record) async {
          callbackCalls++;
          if (callbackCalls == 1) {
            throw StateError('simulated single sink error');
          }
          completedKeys.add(record.taskKey);
        },
      );

      expect(callbackCalls, 2);
      expect(completedKeys, ['ba-prof-1:$code2:0']);
      expect(exportResult.passedCount, 2);

      final reportJson =
          jsonDecode(exportResult.reportFile.readAsStringSync()) as Map<String, dynamic>;
      final summary = reportJson['summary'] as Map<String, dynamic>;
      expect(summary['totalInputTokens'], 4300);
      expect(summary['totalOutputTokens'], 2100);
      expect((summary['totalCostUsd'] as num).toDouble(), closeTo(1.05, 1e-6));

      final downgradeRes = BatchExporter.export(
        repoRoot: tempDir,
        batchId: 'downgrade-check-01',
        records: const [
          BatchQuestionRecord(
            taskKey: 'ba-prof-1:商管-專-商概-A-1:0',
            subject: 'ba-prof-1',
            tcteCode: '商管-專-商概-A-1',
            chapterId: 'ba-prof-1-ch01',
            kpId: 'ba-prof-1-ch01-kp01',
            kpTitle: '知識點 1',
            status: BatchOutcomeStatus.passed,
            stemMd: '題幹',
            options: [
              ValidationOptionInput(key: 'A', textMd: 'A'),
              ValidationOptionInput(key: 'B', textMd: 'B'),
              ValidationOptionInput(key: 'C', textMd: 'C'),
              ValidationOptionInput(key: 'D', textMd: 'D'),
            ],
            answer: 'A',
            explanationMd: '解析',
          ),
        ],
        dryPublish: true,
        curriculumIndexVersionBySubject: const {'ba-prof-1': '108'},
      );
      expect(downgradeRes.passedCount, 0);
      expect(downgradeRes.flaggedCount, 1);
      final downgradeReport =
          jsonDecode(downgradeRes.reportFile.readAsStringSync()) as Map<String, dynamic>;
      final downgradeItem =
          (downgradeReport['questions'] as List<dynamic>).single as Map<String, dynamic>;
      expect(downgradeItem['status'], 'flagged');
      expect(downgradeItem.containsKey('id'), isFalse);

      expect(
        () => BatchExporter.export(
          repoRoot: tempDir,
          batchId: 'batch_01',
          records: const [
            BatchQuestionRecord(
              taskKey: 'ba-prof-1:商管-專-商概-A-1:0',
              subject: 'ba-prof-1',
              tcteCode: '商管-專-商概-A-1',
              chapterId: 'ba-prof-1-ch01',
              kpId: 'ba-prof-1-ch01-kp01',
              kpTitle: '知識點 1',
              status: BatchOutcomeStatus.error,
            ),
          ],
          dryPublish: false,
          curriculumIndexVersionBySubject: const {'ba-prof-1': '108'},
        ),
        throwsArgumentError,
      );

      // IN-04: atomic rewrite leaves no .tmp and append without trailing newline aligns properly
      final cpFile = File('${tempDir.path}/atomic_cp.jsonl');
      final r1 = jsonEncode(
        const BatchQuestionRecord(
          taskKey: 'ba-prof-1:c1:0',
          subject: 'ba-prof-1',
          tcteCode: 'c1',
          chapterId: 'ch01',
          kpId: 'kp01',
          kpTitle: 'KP 1',
          status: BatchOutcomeStatus.passed,
        ).toJson(),
      );
      cpFile.writeAsStringSync('$r1\n{"truncated":');
      final cpLoad = CheckpointStore.loadSync(cpFile, rewriteTruncatedTail: true);
      expect(cpLoad.truncatedTrailingLine, isTrue);
      expect(File('${cpFile.path}.tmp').existsSync(), isFalse);

      cpFile.writeAsStringSync(r1);
      final store = await CheckpointStore.open(cpFile, append: true);
      await store.append(
        const BatchQuestionRecord(
          taskKey: 'ba-prof-1:c2:0',
          subject: 'ba-prof-1',
          tcteCode: 'c2',
          chapterId: 'ch01',
          kpId: 'kp02',
          kpTitle: 'KP 2',
          status: BatchOutcomeStatus.passed,
        ),
      );
      await store.close();
      final afterAppend = CheckpointStore.loadSync(cpFile);
      expect(afterAppend.lineCount, 2);
      expect(afterAppend.truncatedTrailingLine, isFalse);
      expect(
        afterAppend.recordsByTaskKey.keys,
        containsAll(['ba-prof-1:c1:0', 'ba-prof-1:c2:0']),
      );

      final safetyServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => safetyServer.close(force: true));
      safetyServer.listen((req) async {
        await utf8.decoder.bind(req).join();
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'model': 'mock-model',
            'usage': {'prompt_tokens': 100, 'completion_tokens': 50},
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'stemMd': '依公式 \$\$x^2\$\$ 計算企業成本為何？',
                    'options': [
                      {'key': 'A', 'textMd': '選項 A'},
                      {'key': 'B', 'textMd': '選項 B'},
                      {'key': 'C', 'textMd': '選項 C'},
                      {'key': 'D', 'textMd': '選項 D'},
                    ],
                    'answer': 'A',
                    'explanationMd': '故選 A。',
                    'anchorQuote': '這是知識點 1 的核心內文說明，涵蓋商業經營、顧客價值創造、風險控管與企業永續發展策略分析。',
                  }),
                },
              },
            ],
          }),
        );
        await req.response.close();
      });

      final safetyRes = await BatchPipelineRunner.run(
        config: BatchGenerateConfig(
          repoRoot: tempDir,
          batchId: 'safety-prefix-01',
          protocol: 'openai',
          baseUrl: 'http://${safetyServer.address.address}:${safetyServer.port}/v1',
          apiKey: 'sk-test',
          model: 'mock-model',
          pass2Protocol: 'openai',
          pass2BaseUrl: 'http://${safetyServer.address.address}:${safetyServer.port}/v1',
          pass2ApiKey: 'sk-test',
          pass2Model: 'mock-model',
          concurrency: 1,
          maxQuestions: 1,
          maxCostUsd: 10.0,
          dryPublish: true,
        ),
        llmClient: client,
      );
      expect(safetyRes.flaggedCount, 1);
      final safetyReport =
          jsonDecode(safetyRes.reportFile.readAsStringSync()) as Map<String, dynamic>;
      final safetyIssues = (((safetyReport['questions'] as List).single as Map)['verdict']
          ['structuralGate']['issues'] as List);
      expect(safetyIssues.join('\n'), contains('內容安全違規：'));
    });
  });
}
