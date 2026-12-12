import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_batch_cli/ai_batch_cli.dart';
import 'package:test/test.dart';

Directory _createResumeRepo(Directory root) {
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
  for (var i = 1; i <= 4; i++) {
    final code = '商管-專-商概-K-$i';
    entries.add({
      'code': code,
      'officialText': '企業管理與商業機能第 $i 條目',
      'hierarchyPath': ['商業概論', '機能$i'],
    });
    kps.add({
      'id': 'ba-prof-1-ch01-kp0$i',
      'title': '核心知識點 $i',
      'contentMd': '企業第 $i 項核心機能強調顧客導向、流程優化與品質持續改善之管理實務。',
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
          'title': '商業機能導論',
          'summaryMd': '本章探討企業生產、行銷、人力資源與財務管理四大機能的整合運用。',
          'knowledgePoints': kps,
        },
      ],
    }),
  );

  return root;
}

String? _extractCodeTag(String text) {
  final match = RegExp(r'商管-專-商概-K-(\d+)').firstMatch(text);
  if (match != null) return 'K-${match.group(1)}';
  final stemTag = RegExp(r'\[TASK:(K-\d+)\]').firstMatch(text);
  return stemTag?.group(1);
}

void main() {
  group('CheckpointStore & real subprocess kill-and-resume', () {
    test('CheckpointStore discards truncated trailing line on --resume and fails closed on mid-file corruption', () {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_cp_unit_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final cpFile = File('${tempDir.path}/checkpoint.jsonl');
      final valid1 = jsonEncode(
        const BatchQuestionRecord(
          taskKey: 'ba-prof-1:K-1:0',
          subject: 'ba-prof-1',
          tcteCode: 'K-1',
          chapterId: 'ch01',
          kpId: 'kp01',
          kpTitle: 'KP 1',
          status: BatchOutcomeStatus.passed,
        ).toJson(),
      );
      final valid2 = jsonEncode(
        const BatchQuestionRecord(
          taskKey: 'ba-prof-1:K-2:0',
          subject: 'ba-prof-1',
          tcteCode: 'K-2',
          chapterId: 'ch01',
          kpId: 'kp02',
          kpTitle: 'KP 2',
          status: BatchOutcomeStatus.error,
          errorMessage: 'HTTP 500',
        ).toJson(),
      );

      // Trailing partial line is safely discarded and cleaned up
      cpFile.writeAsStringSync('$valid1\n$valid2\n{"taskKey":"ba-prof-1:K-3:0","status":"pas');
      final warnings = <String>[];
      final loaded = CheckpointStore.loadSync(
        cpFile,
        rewriteTruncatedTail: true,
        onWarning: warnings.add,
      );
      expect(loaded.truncatedTrailingLine, isTrue);
      expect(loaded.lineCount, 2);
      expect(loaded.recordsByTaskKey.keys, containsAll(['ba-prof-1:K-1:0', 'ba-prof-1:K-2:0']));
      expect(warnings.length, 1);
      expect(cpFile.readAsStringSync(), '$valid1\n$valid2\n');

      // Non-trailing (middle) corruption MUST fail closed
      cpFile.writeAsStringSync('$valid1\n{"corrupted_mid_line"\n$valid2\n');
      expect(
        () => CheckpointStore.loadSync(cpFile),
        throwsFormatException,
      );
    });

    test('SIGKILL mid-run + truncated trailing JSONL + --resume sends 0 duplicate API calls, retries error, and produces 100% complete output', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_e2e_kill_');
      Process? child1;
      addTearDown(() async {
        if (child1 != null) {
          child1.kill(ProcessSignal.sigkill);
          await child1.exitCode.timeout(
            const Duration(seconds: 3),
            onTimeout: () => -1,
          );
        }
        if (tempDir.existsSync()) {
          for (var i = 0; i < 5; i++) {
            try {
              tempDir.deleteSync(recursive: true);
              break;
            } on FileSystemException {
              await Future<void>.delayed(const Duration(milliseconds: 100));
            }
          }
        }
      });
      _createResumeRepo(tempDir);

      const secretApiKey = 'sk-test-kill-resume-secret-777';
      const batchId = 'kill-resume-01';

      var round = 1;
      final round1Pass1Calls = <String, int>{};
      final round1Pass2Calls = <String, int>{};
      final round2Pass1Calls = <String, int>{};
      final round2Pass2Calls = <String, int>{};
      final pendingStallCompleters = <Completer<void>>[];

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        for (final c in pendingStallCompleters) {
          if (!c.isCompleted) c.complete();
        }
        await server.close(force: true);
      });

      server.listen((HttpRequest request) async {
        final bodyStr = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(bodyStr) as Map<String, dynamic>;
        final messages = decoded['messages'] as List<dynamic>? ?? const [];
        final systemMsg = messages.isNotEmpty
            ? (messages.first as Map)['content'].toString()
            : '';
        final userMsg = messages.isNotEmpty
            ? (messages.last as Map)['content'].toString()
            : '';
        final isPass2 = systemMsg.contains('獨立解題專家') ||
            userMsg.contains('[待解測驗資料]');
        final codeTag = _extractCodeTag(userMsg) ?? 'UNKNOWN';

        if (round == 1) {
          if (isPass2) {
            round1Pass2Calls[codeTag] = (round1Pass2Calls[codeTag] ?? 0) + 1;
          } else {
            round1Pass1Calls[codeTag] = (round1Pass1Calls[codeTag] ?? 0) + 1;
          }
        } else {
          if (isPass2) {
            round2Pass2Calls[codeTag] = (round2Pass2Calls[codeTag] ?? 0) + 1;
          } else {
            round2Pass1Calls[codeTag] = (round2Pass1Calls[codeTag] ?? 0) + 1;
          }
        }

        // In Round 1: K-1 passes, K-2 Pass 2 fails with HTTP 500 -> error, K-3 stalls until SIGKILL
        if (round == 1 && !isPass2 && codeTag == 'K-3') {
          final stall = Completer<void>();
          pendingStallCompleters.add(stall);
          await stall.future.timeout(
            const Duration(seconds: 15),
            onTimeout: () {},
          );
          try {
            request.response.statusCode = 500;
            await request.response.close();
          } catch (_) {}
          return;
        }

        if (round == 1 && isPass2 && codeTag == 'K-2') {
          request.response.statusCode = 500;
          request.response.headers.set('retry-after', '1');
          request.response.write('simulated transient 500');
          await request.response.close();
          return;
        }

        final idx = codeTag.replaceFirst('K-', '');
        var matchedKey = 'A';
        if (isPass2) {
          for (final m in RegExp(r'^([A-D])\.\s*(.+)$', multiLine: true)
              .allMatches(userMsg)) {
            if ((m.group(2) ?? '').contains('強調顧客導向')) {
              matchedKey = m.group(1)!;
              break;
            }
          }
        }
        final contentObj = isPass2
            ? {
                'answer': matchedKey,
                'rationale': '依題幹條件 [TASK:$codeTag] 推論強調顧客導向與品質持續改善最正確。',
              }
            : {
                'stemMd': '[TASK:$codeTag] 針對商業機能第 $idx 項核心應用，下列敘述何者最正確？',
                'options': [
                  {'key': 'A', 'textMd': '強調顧客導向與品質持續改善 ($codeTag)'},
                  {'key': 'B', 'textMd': '完全禁止跨部門整合 ($codeTag)'},
                  {'key': 'C', 'textMd': '拒絕進行流程優化 ($codeTag)'},
                  {'key': 'D', 'textMd': '忽略財務與人力協調 ($codeTag)'},
                ],
                'answer': 'A',
                'explanationMd': '依課綱核心機能說明，強調顧客導向、流程優化與品質持續改善，故選 A。',
                'anchorQuote':
                    '企業第 $idx 項核心機能強調顧客導向、流程優化與品質持續改善之管理實務。',
              };

        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'model': 'mock-gpt-e2e',
            'usage': {'prompt_tokens': 400, 'completion_tokens': 150},
            'choices': [
              {
                'message': {'content': jsonEncode(contentObj)},
              },
            ],
          }),
        );
        await request.response.close();
      });

      final baseUrl = 'http://${server.address.address}:${server.port}/v1';
      final commonArgs = [
        'bin/ai_batch.dart',
        'generate',
        '--repo-root',
        tempDir.path,
        '--batch-id',
        batchId,
        '--protocol',
        'openai',
        '--base-url',
        baseUrl,
        '--model',
        'mock-gpt-e2e',
        '--concurrency',
        '1',
        '--max-questions',
        '4',
        '--max-cost-usd',
        '10.0',
      ];

      final checkpointFile = File(
        '${tempDir.path}/tools/ai_batch_cli/.runs/$batchId/checkpoint.jsonl',
      );

      // Round 1: launch real child process and wait until K-1 (passed) and K-2 (error) are flushed
      child1 = await Process.start(
        'dart',
        commonArgs,
        environment: {'AI_BATCH_API_KEY': secretApiKey},
      );
      final stdout1 = StringBuffer();
      final stderr1 = StringBuffer();
      final sub1Out = child1.stdout.transform(utf8.decoder).listen(stdout1.write);
      final sub1Err = child1.stderr.transform(utf8.decoder).listen(stderr1.write);

      final deadline = DateTime.now().add(const Duration(seconds: 25));
      var seenPassedAndError = false;
      while (DateTime.now().isBefore(deadline)) {
        if (checkpointFile.existsSync()) {
          final lines = checkpointFile
              .readAsLinesSync()
              .where((l) => l.trim().isNotEmpty)
              .toList();
          if (lines.length >= 2) {
            final loaded = CheckpointStore.loadSync(checkpointFile);
            final k1 = loaded.recordsByTaskKey['ba-prof-1:商管-專-商概-K-1:0'];
            final k2 = loaded.recordsByTaskKey['ba-prof-1:商管-專-商概-K-2:0'];
            if (k1?.status == BatchOutcomeStatus.passed &&
                k2?.status == BatchOutcomeStatus.error) {
              seenPassedAndError = true;
              break;
            }
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(seenPassedAndError, isTrue, reason: 'Round 1 did not flush K-1 passed + K-2 error in time');

      // Ensure K-3 has entered stall before killing
      await Future<void>.delayed(const Duration(milliseconds: 100));
      child1.kill(ProcessSignal.sigkill);
      await child1.exitCode;
      child1 = null;
      for (final c in pendingStallCompleters) {
        if (!c.isCompleted) c.complete();
      }
      await sub1Out.cancel();
      await sub1Err.cancel();

      expect(round1Pass1Calls['K-1'], 1);
      expect(round1Pass2Calls['K-1'], 1);
      expect(round1Pass1Calls['K-2'], 1);

      // Simulate power loss mid-write: append truncated partial JSONL line without newline
      checkpointFile.writeAsStringSync(
        '${checkpointFile.readAsStringSync()}{"taskKey":"ba-prof-1:商管-專-商概-K-3:0","status":"pas',
      );

      // Round 2: --resume
      round = 2;
      final child2 = await Process.run(
        'dart',
        [...commonArgs, '--resume'],
        environment: {'AI_BATCH_API_KEY': secretApiKey},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(child2.exitCode, 0, reason: child2.stderr.toString());

      // (a) Terminal task K-1 receives ZERO API requests in Round 2
      expect(round2Pass1Calls['K-1'] ?? 0, 0);
      expect(round2Pass2Calls['K-1'] ?? 0, 0);

      // (b) Previous error task K-2 and remaining K-3, K-4 run once each
      expect(round2Pass1Calls['K-2'], 1);
      expect(round2Pass2Calls['K-2'], 1);
      expect(round2Pass1Calls['K-3'], 1);
      expect(round2Pass2Calls['K-3'], 1);
      expect(round2Pass1Calls['K-4'], 1);
      expect(round2Pass2Calls['K-4'], 1);

      // (c) Trailing truncated JSONL line safely discarded and warning logged
      expect(child2.stderr.toString(), contains('格式殘缺已安全捨棄'));

      // (d) Final outputs 100% aligned with 4 target tasks, zero missing, zero duplicate
      final supplementFile =
          File('${tempDir.path}/data/questions/ba-prof-1/ai-supplement.json');
      final reportFile =
          File('${tempDir.path}/data/ai-batches/$batchId/report.json');
      final reviewFile =
          File('${tempDir.path}/data/ai-batches/$batchId/review.md');

      expect(supplementFile.existsSync(), isTrue);
      expect(reportFile.existsSync(), isTrue);
      expect(reviewFile.existsSync(), isTrue);

      final supplementJson =
          jsonDecode(supplementFile.readAsStringSync()) as Map<String, dynamic>;
      final publishedQuestions =
          supplementJson['questions'] as List<dynamic>;
      expect(publishedQuestions.length, 4);
      final publishedIds = publishedQuestions
          .map((q) => (q as Map)['id'].toString())
          .toSet();
      expect(publishedIds.length, 4);
      expect(
        publishedQuestions.map((q) => (q as Map)['questionNumber']).toList(),
        [1, 2, 3, 4],
      );

      final reportJson =
          jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic>;
      final summary = reportJson['summary'] as Map<String, dynamic>;
      expect(summary['total'], 4);
      expect(summary['passed'], 4);
      expect(summary['error'], 0);

      final reviewContent = reviewFile.readAsStringSync();
      for (final id in publishedIds) {
        expect(reviewContent, contains(id));
      }

      // Independent CiVerifier check passes on resumed repo output
      final verifyRes = CiVerifier.verify(repoRoot: tempDir);
      expect(verifyRes.passed, isTrue, reason: verifyRes.errors.join('\n'));

      // (e) Zero API key leakage across all outputs and streams
      expect(stdout1.toString(), isNot(contains(secretApiKey)));
      expect(stderr1.toString(), isNot(contains(secretApiKey)));
      expect(child2.stdout.toString(), isNot(contains(secretApiKey)));
      expect(child2.stderr.toString(), isNot(contains(secretApiKey)));
      expect(checkpointFile.readAsStringSync(), isNot(contains(secretApiKey)));
      expect(supplementFile.readAsStringSync(), isNot(contains(secretApiKey)));
      expect(reportFile.readAsStringSync(), isNot(contains(secretApiKey)));
      expect(reviewContent, isNot(contains(secretApiKey)));
    });

    test('--no-retry-errors skips retrying previously failed error tasks on --resume', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_noretry_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createResumeRepo(tempDir);

      const batchId = 'no-retry-01';
      final cpFile = CheckpointStore.defaultFile(tempDir, batchId);
      cpFile.parent.createSync(recursive: true);
      cpFile.writeAsStringSync(
        '${jsonEncode(const BatchQuestionRecord(
          taskKey: 'ba-prof-1:商管-專-商概-K-1:0',
          subject: 'ba-prof-1',
          tcteCode: '商管-專-商概-K-1',
          chapterId: 'ba-prof-1-ch01',
          kpId: 'ba-prof-1-ch01-kp01',
          kpTitle: '核心知識點 1',
          status: BatchOutcomeStatus.error,
          errorMessage: 'HTTP 500 prior',
        ).toJson())}\n',
      );

      final seenPass1Tags = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        final body = await utf8.decoder.bind(req).join();
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final messages = decoded['messages'] as List<dynamic>;
        final systemMsg = (messages.first as Map)['content'].toString();
        final userMsg = (messages.last as Map)['content'].toString();
        final isPass2 = systemMsg.contains('獨立解題專家') ||
            userMsg.contains('[待解測驗資料]');
        final codeTag = _extractCodeTag(userMsg) ?? 'UNKNOWN';
        if (!isPass2) seenPass1Tags.add(codeTag);

        final idx = codeTag.replaceFirst('K-', '');
        var matchedKey = 'A';
        if (isPass2) {
          for (final m in RegExp(r'^([A-D])\.\s*(.+)$', multiLine: true)
              .allMatches(userMsg)) {
            if ((m.group(2) ?? '').contains('正確選項')) {
              matchedKey = m.group(1)!;
              break;
            }
          }
        }
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'model': 'mock-gpt',
            'usage': {'prompt_tokens': 100, 'completion_tokens': 50},
            'choices': [
              {
                'message': {
                  'content': jsonEncode(
                    isPass2
                        ? {'answer': matchedKey, 'rationale': '正確選項推論。'}
                        : {
                            'stemMd': '[TASK:$codeTag] 題目 $idx',
                            'options': [
                              {'key': 'A', 'textMd': '正確選項 $codeTag'},
                              {'key': 'B', 'textMd': '誘答 B $codeTag'},
                              {'key': 'C', 'textMd': '誘答 C $codeTag'},
                              {'key': 'D', 'textMd': '誘答 D $codeTag'},
                            ],
                            'answer': 'A',
                            'explanationMd': '故選 A。',
                            'anchorQuote':
                                '企業第 $idx 項核心機能強調顧客導向、流程優化與品質持續改善之管理實務。',
                          },
                  ),
                },
              },
            ],
          }),
        );
        await req.response.close();
      });

      final res = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          tempDir.path,
          '--batch-id',
          batchId,
          '--base-url',
          'http://${server.address.address}:${server.port}/v1',
          '--model',
          'mock-gpt',
          '--concurrency',
          '1',
          '--max-questions',
          '4',
          '--resume',
          '--no-retry-errors',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-noretry'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(res.exitCode, 0, reason: res.stderr.toString());
      expect(seenPass1Tags, isNot(contains('K-1')));
      expect(seenPass1Tags, containsAll(['K-2', 'K-3', 'K-4']));

      final reportJson = jsonDecode(
        File('${tempDir.path}/data/ai-batches/$batchId/report.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((reportJson['summary'] as Map)['passed'], 3);
      expect((reportJson['summary'] as Map)['error'], 1);
    });
  });
}
