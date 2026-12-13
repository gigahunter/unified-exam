import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_batch_cli/ai_batch_cli.dart';
import 'package:test/test.dart';

Directory _createMiniRepo(Directory root, {int kpCount = 6}) {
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
  for (var i = 1; i <= kpCount; i++) {
    final code = '商管-專-商概-A-$i';
    final kpId = 'ba-prof-1-ch01-kp0$i';
    entries.add({
      'code': code,
      'officialText': '商業基本概念與經營環境單元條目 $i',
      'hierarchyPath': ['商業概論', '基本概念', '條目$i'],
    });
    kps.add({
      'id': kpId,
      'title': '知識點 $i',
      'contentMd':
          '這是知識點 $i 的核心內文說明，涵蓋企業經營環境、利害關係人與永續發展的重要觀念與實務應用分析。',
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
          'title': '商業基本概念',
          'summaryMd': '本章節介紹商業本質、企業社會責任與利害關係人管理。',
          'knowledgePoints': kps,
        },
      ],
    }),
  );

  return root;
}

Future<HttpServer> _startMockOpenAiServer({
  required void Function(String body, Map<String, String> headers) onRequest,
  Duration responseDelay = Duration.zero,
  required void Function(int active, int maxActive) onConcurrencySample,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  var active = 0;
  var maxObserved = 0;
  var counter = 0;

  server.listen((HttpRequest request) async {
    active++;
    if (active > maxObserved) maxObserved = active;
    onConcurrencySample(active, maxObserved);

    try {
      final body = await utf8.decoder.bind(request).join();
      final headers = <String, String>{};
      request.headers.forEach((name, values) {
        headers[name.toLowerCase()] = values.join(',');
      });
      onRequest(body, headers);

      if (responseDelay > Duration.zero) {
        await Future<void>.delayed(responseDelay);
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final messages = decoded['messages'] as List<dynamic>? ?? const [];
      final systemMsg = messages.isNotEmpty
          ? (messages.first as Map)['content'].toString()
          : '';
      final userMsg = messages.isNotEmpty
          ? (messages.last as Map)['content'].toString()
          : '';

      final isPass2 = systemMsg.contains('獨立解題專家') ||
          userMsg.contains('[待解測驗資料]');

      final Map<String, dynamic> contentObj;
      if (isPass2) {
        var matchedKey = 'A';
        for (final m in RegExp(r'^([A-D])\.\s*(.+)$', multiLine: true)
            .allMatches(userMsg)) {
          if ((m.group(2) ?? '').contains('兼顧經濟、環境與社會責任')) {
            matchedKey = m.group(1)!;
            break;
          }
        }
        contentObj = {
          'answer': matchedKey,
          'rationale': '依題幹條件推論兼顧經濟、環境與社會責任最符合企業永續經營概念。',
        };
      } else {
        counter++;
        const distinctTopics = [
          '企業執行供應鏈減碳轉型時，如何落實環境永續與利害關係人共贏？',
          '零售業者導入人工智慧需求預測系統後，對庫存週轉率與營運成本的影響為何？',
          '跨國電子商務平台在面對跨境物流延遲時，應採取何種顧客服務補救策略？',
          '新創公司申請專利保護與建立商標識別系統，主要屬於企業哪一項無形資產管理？',
          '製造業推行全面品質管理與持續改善文化，最重視全體員工的哪種參與機制？',
          '連鎖餐飲品牌透過會員分級制度提升回購率，屬於行銷組合中哪一項關係行銷應用？',
          '科技公司定期發布 ESG 永續報告書並揭露碳盤查資訊，旨在強化哪項治理目標？',
          '中小企業在評估數位轉型雲端架構方案時，應優先考量哪一項資訊安全與彈性指標？',
        ];
        final topicStem = distinctTopics[(counter - 1) % distinctTopics.length];
        contentObj = {
          'stemMd': '第 $counter 題：$topicStem',
          'options': [
            {'key': 'A', 'textMd': '兼顧經濟、環境與社會責任 ($counter)'},
            {'key': 'B', 'textMd': '僅追求短期股價最大化 ($counter)'},
            {'key': 'C', 'textMd': '完全忽視供應鏈與員工權益 ($counter)'},
            {'key': 'D', 'textMd': '免除所有法規遵循成本 ($counter)'},
          ],
          'answer': 'A',
          'explanationMd': '企業永續發展須兼顧經濟、環境與社會責任，故選 A。',
          'anchorQuote': '本章節介紹商業本質、企業社會責任與利害關係人管理。',
        };
      }

      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'model': decoded['model'] ?? 'mock-gpt-1',
          'usage': {'prompt_tokens': 1000, 'completion_tokens': 300},
          'choices': [
            {
              'message': {'content': jsonEncode(contentObj)},
            },
          ],
        }),
      );
    } finally {
      active--;
      await request.response.close();
    }
  });

  return server;
}

void main() {
  group('Concurrency, budget cap, and API key non-disclosure', () {
    test('rejects concurrency > 3 at both runner and CLI (exit 2)', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_conc_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createMiniRepo(tempDir, kpCount: 2);

      final client = LlmClient();
      addTearDown(client.close);

      await expectLater(
        () => BatchPipelineRunner.run(
          config: BatchGenerateConfig(
            repoRoot: tempDir,
            batchId: 'conc-test-01',
            protocol: 'openai',
            baseUrl: 'http://127.0.0.1:1/v1',
            apiKey: 'sk-test-unused',
            model: 'mock-model',
            pass2Protocol: 'openai',
            pass2BaseUrl: 'http://127.0.0.1:1/v1',
            pass2ApiKey: 'sk-test-unused',
            pass2Model: 'mock-model',
            concurrency: 4,
          ),
          llmClient: client,
        ),
        throwsRangeError,
      );

      final cliResult = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          tempDir.path,
          '--model',
          'mock-model',
          '--concurrency',
          '4',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-cli-secret-4'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(cliResult.exitCode, 2);
      expect(cliResult.stderr.toString(), contains('--concurrency'));
      expect(cliResult.stderr.toString(), contains('1 與 3'));
      expect(cliResult.stdout.toString(), isNot(contains('sk-test-cli-secret-4')));
      expect(cliResult.stderr.toString(), isNot(contains('sk-test-cli-secret-4')));
    });

    test('caps active HTTP requests at concurrency=3 and never overshoots --max-cost-usd or --max-questions', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_budget_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createMiniRepo(tempDir, kpCount: 6);

      const secretApiKey = 'sk-test-secret-never-leak-budget-999';
      var maxObservedActive = 0;
      var totalHttpCalls = 0;

      final server = await _startMockOpenAiServer(
        responseDelay: const Duration(milliseconds: 120),
        onRequest: (body, headers) {
          totalHttpCalls++;
          expect(headers['authorization'], 'Bearer $secretApiKey');
        },
        onConcurrencySample: (active, maxActive) {
          if (maxActive > maxObservedActive) maxObservedActive = maxActive;
        },
      );
      addTearDown(() => server.close(force: true));

      final baseUrl = 'http://${server.address.address}:${server.port}/v1';

      // 1. concurrency=3 with 6 questions -> active HTTP calls <= 3 (and > 1)
      final client = LlmClient();
      addTearDown(client.close);
      final concResult = await BatchPipelineRunner.run(
        config: BatchGenerateConfig(
          repoRoot: tempDir,
          batchId: 'budget-conc-3',
          protocol: 'openai',
          baseUrl: baseUrl,
          apiKey: secretApiKey,
          model: 'mock-gpt-1',
          pass2Protocol: 'openai',
          pass2BaseUrl: baseUrl,
          pass2ApiKey: secretApiKey,
          pass2Model: 'mock-gpt-1',
          concurrency: 3,
          maxQuestions: 6,
          maxCostUsd: 100.0,
          dryPublish: true,
        ),
        llmClient: client,
      );
      expect(concResult.passedCount, 6);
      expect(maxObservedActive, lessThanOrEqualTo(3));
      expect(maxObservedActive, greaterThan(1));

      // 2. Synchronous budget reservation prevents overshoot under concurrency=3
      // Estimated cost per task: (2400*1000 + 700*1000)/1e6 = 3.1 USD.
      // With maxCostUsd = 6.5 USD, max 2 tasks can be reserved (6.2 <= 6.5 < 9.3).
      totalHttpCalls = 0;
      final cliRes = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          tempDir.path,
          '--batch-id',
          'budget-cap-cli',
          '--protocol',
          'openai',
          '--base-url',
          baseUrl,
          '--model',
          'mock-gpt-1',
          '--concurrency',
          '3',
          '--max-questions',
          '6',
          '--max-cost-usd',
          '6.5',
          '--input-price-per-1m',
          '1000',
          '--output-price-per-1m',
          '1000',
          '--dry-publish',
        ],
        environment: {'AI_BATCH_API_KEY': secretApiKey},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(cliRes.exitCode, 0, reason: cliRes.stderr.toString());
      expect(totalHttpCalls, 4);

      final reportFile = File('${tempDir.path}/data/ai-batches/budget-cap-cli/report.json');
      final reviewFile = File('${tempDir.path}/data/ai-batches/budget-cap-cli/review.md');
      final checkpointFile =
          File('${tempDir.path}/tools/ai_batch_cli/.runs/budget-cap-cli/checkpoint.jsonl');
      final reportJson = jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic>;
      expect((reportJson['summary'] as Map)['total'], 2);

      // Verify secret API key never leaks to stdout, stderr, or generated files
      expect(cliRes.stdout.toString(), isNot(contains(secretApiKey)));
      expect(cliRes.stderr.toString(), isNot(contains(secretApiKey)));
      expect(reportFile.readAsStringSync(), isNot(contains(secretApiKey)));
      expect(reviewFile.readAsStringSync(), isNot(contains(secretApiKey)));
      expect(checkpointFile.readAsStringSync(), isNot(contains(secretApiKey)));
    });

    test('resolves AI_BATCH_API_KEY, AI_BATCH_BASE_URL, AI_BATCH_MODEL, and AI_BATCH_PASS2_MODEL from environment', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_env_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createMiniRepo(tempDir, kpCount: 1);

      const secretApiKey = 'sk-test-env-resolution-key';
      final observedModels = <String>[];

      final server = await _startMockOpenAiServer(
        onRequest: (body, headers) {
          expect(headers['authorization'], 'Bearer $secretApiKey');
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          observedModels.add(decoded['model'].toString());
        },
        onConcurrencySample: (_, _) {},
      );
      addTearDown(() => server.close(force: true));

      final baseUrl = 'http://${server.address.address}:${server.port}/v1';
      final cliRes = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          tempDir.path,
          '--batch-id',
          'env-resolve-01',
          '--max-questions',
          '1',
          '--dry-publish',
        ],
        environment: {
          'AI_BATCH_API_KEY': secretApiKey,
          'AI_BATCH_BASE_URL': baseUrl,
          'AI_BATCH_MODEL': 'env-pass1-model',
          'AI_BATCH_PASS2_MODEL': 'env-pass2-model',
        },
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(cliRes.exitCode, 0, reason: cliRes.stderr.toString());
      expect(observedModels, ['env-pass1-model', 'env-pass2-model']);

      final reportFile = File('${tempDir.path}/data/ai-batches/env-resolve-01/report.json');
      final reportJson = jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic>;
      final questions = reportJson['questions'] as List<dynamic>;
      expect(questions, hasLength(1));
      expect(((questions.first as Map)['verdict'] as Map)['pass2Model'], 'env-pass2-model');
    });
  });
}
