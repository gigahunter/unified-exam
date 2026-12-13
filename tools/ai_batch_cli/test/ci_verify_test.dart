import 'dart:convert';
import 'dart:io';

import 'package:ai_batch_cli/ai_batch_cli.dart';
import 'package:test/test.dart';

Directory _createCurriculumRepo(Directory root) {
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

  File('${root.path}/data/curriculum-index/ba-prof-1.json').writeAsStringSync(
    jsonEncode({
      'curriculumGeneration': '108',
      'provenance': {'retrievedAt': '2026-12-01'},
      'entries': [
        {
          'code': '商管-專-商概-A-1',
          'officialText': '商業基本概念',
          'hierarchyPath': ['商業概論', '基本概念'],
        },
      ],
    }),
  );

  File('${root.path}/data/curriculum/ba-prof-1.json').writeAsStringSync(
    jsonEncode({
      'subject': 'ba-prof-1',
      'chapters': [
        {
          'id': 'ba-prof-1-ch01',
          'title': '商業基本概念',
          'summaryMd': '商業是指以營利為目的並透過交易滿足人類需求的經濟活動。',
          'knowledgePoints': [
            {
              'id': 'ba-prof-1-ch01-kp01',
              'title': '商業的意義',
              'contentMd': '現代商業強調顧客價值創造、數位轉型與企業永續治理。',
              'tcteCodes': ['商管-專-商概-A-1'],
            },
          ],
        },
      ],
    }),
  );

  return root;
}

void _writeValidPublishedAndReport(
  Directory repoRoot, {
  String batchId = 'batch-20261212-01',
  bool agreed = true,
  String? overrideAnswer,
  String? overrideExplanation,
  String? overrideAnchorQuote,
  String? overridePublishedStemMd,
  List<Map<String, dynamic>>? overridePublishedOptions,
  String? overrideReportAnswer,
  String? overridePass1Answer,
  String? overridePass2Answer,
  String? overrideReportStemMd,
  List<Map<String, dynamic>>? overrideReportOptions,
  double? overrideSummarySuspiciousRate,
  int extraFlaggedInReport = 0,
  int extraPassedInReport = 0,
  int extraDedupRejectedInReport = 0,
}) {
  final token = BatchExporter.sanitizeBatchToken(batchId);
  final qId = 'ai-ba-prof-1-$token-1';
  const anchor = '現代商業強調顧客價值創造、數位轉型與企業永續治理。';
  const defaultStem = '現代商業在數位轉型過程中，最核心的價值創造焦點為何？';
  const defaultOptions = [
    {'key': 'A', 'textMd': '顧客價值創造與企業永續治理'},
    {'key': 'B', 'textMd': '消滅所有實體通路門市'},
    {'key': 'C', 'textMd': '禁止使用顧客回饋數據'},
    {'key': 'D', 'textMd': '忽略供應鏈合規風險'},
  ];

  final publishedBundle = {
    'schemaVersion': 1,
    'subject': 'ba-prof-1',
    'year': 900,
    'source': 'ai_generated',
    'provenance': {
      'sourceUrl': 'https://github.com/gigahunter/unified-exam/tree/main/data/ai-batches/$batchId',
      'retrievedAt': '2026-12-12',
      'model': 'gpt-5-mini',
      'pass2Model': 'claude-sonnet',
      'specVersion': '1.0.0',
      'pipelineVersion': '1.0.0',
      'curriculumIndexVersion': '108@2026-12-01',
    },
    'curriculumGeneration': '108',
    'groups': const [],
    'questions': [
      {
        'id': qId,
        'subject': 'ba-prof-1',
        'year': 900,
        'questionNumber': 1,
        'groupId': null,
        'groupOrder': null,
        'type': 'single_choice',
        'chapterId': 'ba-prof-1-ch01',
        'topicTags': ['ba-prof-1-ch01-kp01'],
        'tcteLearningCodes': ['商管-專-商概-A-1'],
        'stemMd': overridePublishedStemMd ?? defaultStem,
        'options': overridePublishedOptions ?? defaultOptions,
        'answer': overrideAnswer ?? 'A',
        'explanationMd': overrideExplanation ?? '依課綱核心概念，現代商業強調顧客價值創造與永續治理，故選 A。',
        'images': const [],
        'isDeprecated': false,
        'revision': 1,
      },
    ],
  };

  File('${repoRoot.path}/data/questions/ba-prof-1/ai-supplement.json')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(publishedBundle));

  final reportQuestions = <Map<String, dynamic>>[
    {
      'id': qId,
      'taskKey': 'ba-prof-1:商管-專-商概-A-1:0',
      'subject': 'ba-prof-1',
      'tcteCode': '商管-專-商概-A-1',
      'chapterId': 'ba-prof-1-ch01',
      'kpId': 'ba-prof-1-ch01-kp01',
      'kpTitle': '商業的意義',
      'status': 'passed',
      'stemMd': overrideReportStemMd ?? defaultStem,
      'options': overrideReportOptions ?? defaultOptions,
      'answer': overrideReportAnswer ?? 'A',
      'anchorQuote': overrideAnchorQuote ?? anchor,
      'verdict': {
        'schemaVersion': 1,
        'specVersion': '1.0.0',
        'validatedAt': '2026-12-12T00:00:00Z',
        'structuralGate': {'passed': true, 'issues': const []},
        'pass1Answer': overridePass1Answer ?? 'A',
        'pass1Rationale': '故選 A。',
        'pass2Answer': overridePass2Answer ?? (agreed ? 'A' : 'B'),
        'pass2Rationale': '推導為 ${agreed ? 'A' : 'B'}。',
        'pass2Model': 'claude-sonnet',
        'agreed': agreed,
        'anchorQuote': overrideAnchorQuote ?? anchor,
      },
    },
  ];

  for (var i = 0; i < extraPassedInReport; i++) {
    reportQuestions.add({
      'taskKey': 'ba-prof-1:extra-pass:$i',
      'status': 'passed',
      'verdict': {'agreed': true, 'structuralGate': {'passed': true, 'issues': []}},
    });
  }
  for (var i = 0; i < extraFlaggedInReport; i++) {
    reportQuestions.add({
      'taskKey': 'ba-prof-1:extra-flag:$i',
      'status': 'flagged',
      'verdict': {'agreed': false, 'structuralGate': {'passed': true, 'issues': []}},
    });
  }
  for (var i = 0; i < extraDedupRejectedInReport; i++) {
    reportQuestions.add({
      'taskKey': 'ba-prof-1:extra-dedup:$i',
      'status': 'dedup_rejected',
    });
  }

  final total = reportQuestions.length;
  final reportDir = Directory('${repoRoot.path}/data/ai-batches/$batchId')
    ..createSync(recursive: true);
  File('${reportDir.path}/report.json').writeAsStringSync(
    jsonEncode({
      'schemaVersion': 1,
      'batchId': batchId,
      'batchToken': token,
      'generatedAt': '2026-12-12',
      'dryPublish': false,
      'summary': {
        'total': total,
        'evaluated': 1 + extraPassedInReport + extraFlaggedInReport,
        'passed': 1 + extraPassedInReport,
        'flagged': extraFlaggedInReport,
        'error': 0,
        'dedupRejected': extraDedupRejectedInReport,
        if (overrideSummarySuspiciousRate != null)
          'suspiciousRate': overrideSummarySuspiciousRate,
      },
      'questions': reportQuestions,
    }),
  );
}

void main() {
  group('sanitizeBatchToken, --dry-publish, and CiVerifier', () {
    test('sanitizeBatchToken strips hyphens/symbols into [a-z0-9]+ and rejects empty tokens', () async {
      final token = BatchExporter.sanitizeBatchToken('batch-20261212-01');
      expect(token, 'batch2026121201');
      expect(
        CiVerifier.aiQuestionIdRegex.hasMatch('ai-ba-prof-1-$token-1'),
        isTrue,
      );

      expect(
        () => BatchExporter.sanitizeBatchToken('---!!!'),
        throwsArgumentError,
      );

      final cliRes = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--batch-id',
          '---!!!',
          '--model',
          'mock-model',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-unused'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(cliRes.exitCode, 2);
    });

    test('--dry-publish skips data/questions/ writes, creates dry_publish_passed.json, and passes CiVerifier', () async {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_drypub_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createCurriculumRepo(tempDir);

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
        var matchedKey = 'A';
        if (isPass2) {
          for (final m in RegExp(r'^([A-D])\.\s*(.+)$', multiLine: true)
              .allMatches(userMsg)) {
            if ((m.group(2) ?? '').contains('顧客價值創造')) {
              matchedKey = m.group(1)!;
              break;
            }
          }
        }
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'model': 'mock-model',
            'usage': {'prompt_tokens': 500, 'completion_tokens': 200},
            'choices': [
              {
                'message': {
                  'content': jsonEncode(
                    isPass2
                        ? {'answer': matchedKey, 'rationale': '符合商業本質定義。'}
                        : {
                            'stemMd': '下列何者最能描述現代商業的核心目標？',
                            'options': [
                              {'key': 'A', 'textMd': '顧客價值創造與永續治理'},
                              {'key': 'B', 'textMd': '完全排除顧客互動'},
                              {'key': 'C', 'textMd': '拒絕對外揭露資訊'},
                              {'key': 'D', 'textMd': '停止數位轉型投資'},
                            ],
                            'answer': 'A',
                            'explanationMd': '現代商業強調顧客價值創造與企業永續治理，故選 A。',
                            'anchorQuote': '現代商業強調顧客價值創造、數位轉型與企業永續治理。',
                          },
                  ),
                },
              },
            ],
          }),
        );
        await req.response.close();
      });

      final baseUrl = 'http://${server.address.address}:${server.port}/v1';
      final cliRes = await Process.run(
        'dart',
        [
          'bin/ai_batch.dart',
          'generate',
          '--repo-root',
          tempDir.path,
          '--batch-id',
          'pilot-dry-01',
          '--base-url',
          baseUrl,
          '--model',
          'mock-model',
          '--max-questions',
          '1',
          '--dry-publish',
        ],
        environment: {'AI_BATCH_API_KEY': 'sk-test-drypub'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(cliRes.exitCode, 0, reason: cliRes.stderr.toString());

      expect(
        File('${tempDir.path}/data/questions/ba-prof-1/ai-supplement.json').existsSync(),
        isFalse,
      );
      expect(
        File('${tempDir.path}/data/ai-batches/pilot-dry-01/report.json').existsSync(),
        isTrue,
      );
      expect(
        File('${tempDir.path}/data/ai-batches/pilot-dry-01/review.md').existsSync(),
        isTrue,
      );
      expect(
        File('${tempDir.path}/tools/ai_batch_cli/.runs/pilot-dry-01/dry_publish_passed.json')
            .existsSync(),
        isTrue,
      );

      final verifyResult = CiVerifier.verify(repoRoot: tempDir);
      expect(verifyResult.passed, isTrue, reason: verifyResult.errors.join('\n'));
    });

    test('CiVerifier passes valid published batch alongside dry-publish pilot report', () {
      final tempDir = Directory.systemTemp.createTempSync('ai_batch_civ_ok_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      _createCurriculumRepo(tempDir);
      _writeValidPublishedAndReport(tempDir);

      // Add an unrelated dry-publish pilot report with unpublished passed questions
      final pilotDir = Directory('${tempDir.path}/data/ai-batches/pilot-001')
        ..createSync(recursive: true);
      File('${pilotDir.path}/report.json').writeAsStringSync(
        jsonEncode({
          'batchId': 'pilot-001',
          'dryPublish': true,
          'summary': {'total': 10, 'passed': 8, 'flagged': 2, 'error': 0},
          'questions': [
            {
              'id': 'ai-ba-prof-1-pilot001-1',
              'status': 'passed',
              'verdict': {'agreed': true, 'structuralGate': {'passed': true, 'issues': []}},
            },
          ],
        }),
      );

      final res = CiVerifier.verify(repoRoot: tempDir);
      expect(res.passed, isTrue, reason: res.errors.join('\n'));
      expect(res.publishedQuestionCount, 1);
      expect(res.reportCount, 2);
    });

    test('CiVerifier blocks structural violation, missing report, agreed=false, and suspiciousRate > 0.25', () {
      // 1. StructuralGate violation (letterMismatch + anchorQuoteNotFound)
      final dirStruct = Directory.systemTemp.createTempSync('ai_batch_civ_struct_');
      addTearDown(() => dirStruct.deleteSync(recursive: true));
      _createCurriculumRepo(dirStruct);
      _writeValidPublishedAndReport(
        dirStruct,
        overrideExplanation: '本題經計算後正解為 B。',
        overrideAnchorQuote: '這是一段課綱章節內完全不存在的偽造引句內容。',
      );
      final structRes = CiVerifier.verify(repoRoot: dirStruct);
      expect(structRes.passed, isFalse);
      expect(structRes.errors.join('\n'), contains('letterMismatch'));
      expect(structRes.errors.join('\n'), contains('anchorQuoteNotFound'));

      // 2. Missing report.json record
      final dirMissingReport = Directory.systemTemp.createTempSync('ai_batch_civ_norep_');
      addTearDown(() => dirMissingReport.deleteSync(recursive: true));
      _createCurriculumRepo(dirMissingReport);
      _writeValidPublishedAndReport(dirMissingReport);
      File('${dirMissingReport.path}/data/ai-batches/batch-20261212-01/report.json')
          .deleteSync();
      final missingRes = CiVerifier.verify(repoRoot: dirMissingReport);
      expect(missingRes.passed, isFalse);
      expect(missingRes.errors.join('\n'), contains('未在 data/ai-batches'));

      // 3. agreed == false sneaked into published file
      final dirDisagree = Directory.systemTemp.createTempSync('ai_batch_civ_disagree_');
      addTearDown(() => dirDisagree.deleteSync(recursive: true));
      _createCurriculumRepo(dirDisagree);
      _writeValidPublishedAndReport(dirDisagree, agreed: false);
      final disagreeRes = CiVerifier.verify(repoRoot: dirDisagree);
      expect(disagreeRes.passed, isFalse);
      expect(disagreeRes.errors.join('\n'), contains('agreed 非 true'));

      // 4. Suspicious rate 0.26 > 0.25
      final dirRate = Directory.systemTemp.createTempSync('ai_batch_civ_rate_');
      addTearDown(() => dirRate.deleteSync(recursive: true));
      _createCurriculumRepo(dirRate);
      _writeValidPublishedAndReport(
        dirRate,
        extraPassedInReport: 73,
        extraFlaggedInReport: 26,
      );
      final rateRes = CiVerifier.verify(repoRoot: dirRate);
      expect(rateRes.passed, isFalse);
      expect(rateRes.errors.join('\n'), contains('超過門檻'));
    });

    test('CR-04: CiVerifier excludes dedup_rejected from suspiciousRate denominator and detects forged summary.suspiciousRate', () {
      final dirMasked = Directory.systemTemp.createTempSync('ai_batch_civ_dedup_');
      addTearDown(() => dirMasked.deleteSync(recursive: true));
      _createCurriculumRepo(dirMasked);
      _writeValidPublishedAndReport(
        dirMasked,
        extraFlaggedInReport: 1,
        extraDedupRejectedInReport: 8,
      );
      final maskedRes = CiVerifier.verify(repoRoot: dirMasked);
      expect(maskedRes.passed, isFalse);
      expect(maskedRes.errors.join('\n'), contains('50.00%'));
      expect(maskedRes.errors.join('\n'), contains('超過門檻'));

      final dirForged = Directory.systemTemp.createTempSync('ai_batch_civ_forged_');
      addTearDown(() => dirForged.deleteSync(recursive: true));
      _createCurriculumRepo(dirForged);
      _writeValidPublishedAndReport(
        dirForged,
        extraPassedInReport: 3,
        extraFlaggedInReport: 1,
        overrideSummarySuspiciousRate: 0.10,
      );
      final forgedRes = CiVerifier.verify(repoRoot: dirForged);
      expect(forgedRes.passed, isFalse);
      expect(forgedRes.errors.join('\n'), contains('summary.suspiciousRate'));
    });

    test('CR-05: CiVerifier enforces non-empty answer, pass1/pass2 consensus, and stemMd/options reconciliation', () {
      final dirEmptyAns = Directory.systemTemp.createTempSync('ai_batch_civ_empans_');
      addTearDown(() => dirEmptyAns.deleteSync(recursive: true));
      _createCurriculumRepo(dirEmptyAns);
      _writeValidPublishedAndReport(dirEmptyAns, overrideReportAnswer: '');
      final emptyAnsRes = CiVerifier.verify(repoRoot: dirEmptyAns);
      expect(emptyAnsRes.passed, isFalse);
      expect(emptyAnsRes.errors.join('\n'), contains('報告/雙趟結論'));

      final dirPassMismatch = Directory.systemTemp.createTempSync('ai_batch_civ_p1p2_');
      addTearDown(() => dirPassMismatch.deleteSync(recursive: true));
      _createCurriculumRepo(dirPassMismatch);
      _writeValidPublishedAndReport(
        dirPassMismatch,
        overridePass1Answer: 'B',
        overridePass2Answer: 'B',
      );
      final passMismatchRes = CiVerifier.verify(repoRoot: dirPassMismatch);
      expect(passMismatchRes.passed, isFalse);
      expect(passMismatchRes.errors.join('\n'), contains('報告/雙趟結論'));

      final dirStemTampered = Directory.systemTemp.createTempSync('ai_batch_civ_stem_');
      addTearDown(() => dirStemTampered.deleteSync(recursive: true));
      _createCurriculumRepo(dirStemTampered);
      _writeValidPublishedAndReport(
        dirStemTampered,
        overridePublishedStemMd: '竄改後的題幹文字，與報告記錄不同。',
      );
      final stemRes = CiVerifier.verify(repoRoot: dirStemTampered);
      expect(stemRes.passed, isFalse);
      expect(stemRes.errors.join('\n'), contains('stemMd'));

      final dirOptsTampered = Directory.systemTemp.createTempSync('ai_batch_civ_opts_');
      addTearDown(() => dirOptsTampered.deleteSync(recursive: true));
      _createCurriculumRepo(dirOptsTampered);
      _writeValidPublishedAndReport(
        dirOptsTampered,
        overridePublishedOptions: const [
          {'key': 'A', 'textMd': '被竄改的選項 A'},
          {'key': 'B', 'textMd': '消滅所有實體通路門市'},
          {'key': 'C', 'textMd': '禁止使用顧客回饋數據'},
          {'key': 'D', 'textMd': '忽略供應鏈合規風險'},
        ],
      );
      final optsRes = CiVerifier.verify(repoRoot: dirOptsTampered);
      expect(optsRes.passed, isFalse);
      expect(optsRes.errors.join('\n'), contains('options'));
    });

    test('WR-07 & CR-01: CiVerifier handles malformed questions safely and checks questionNumber, topicTags, and (subject, year) uniqueness', () {
      // 1. Malformed questions (non-List) does not throw TypeError
      final dirMalformed = Directory.systemTemp.createTempSync('ai_batch_civ_malformed_');
      addTearDown(() => dirMalformed.deleteSync(recursive: true));
      _createCurriculumRepo(dirMalformed);
      _writeValidPublishedAndReport(dirMalformed);
      final pubFile = File(
        '${dirMalformed.path}/data/questions/ba-prof-1/ai-supplement.json',
      );
      final malDoc = jsonDecode(pubFile.readAsStringSync()) as Map<String, dynamic>;
      malDoc['questions'] = {'not': 'a-list'};
      pubFile.writeAsStringSync(jsonEncode(malDoc));
      final malformedRes = CiVerifier.verify(repoRoot: dirMalformed);
      expect(malformedRes.passed, isFalse);
      expect(malformedRes.errors.join('\n'), contains('questions 必須為 JSON 陣列'));

      // 2. Duplicate questionNumber & unknown topicTag
      final dirFieldErr = Directory.systemTemp.createTempSync('ai_batch_civ_qnum_');
      addTearDown(() => dirFieldErr.deleteSync(recursive: true));
      _createCurriculumRepo(dirFieldErr);
      _writeValidPublishedAndReport(dirFieldErr);
      final fieldFile = File(
        '${dirFieldErr.path}/data/questions/ba-prof-1/ai-supplement.json',
      );
      final fieldDoc = jsonDecode(fieldFile.readAsStringSync()) as Map<String, dynamic>;
      final firstQ = Map<String, dynamic>.from(
        (fieldDoc['questions'] as List).first as Map,
      );
      final secondQ = Map<String, dynamic>.from(firstQ)
        ..['id'] = 'ai-ba-prof-1-batch2026121201-2'
        ..['topicTags'] = ['ba-prof-1-ch01-unknown'];
      fieldDoc['questions'] = [firstQ, secondQ];
      fieldFile.writeAsStringSync(jsonEncode(fieldDoc));

      final repFile = File(
        '${dirFieldErr.path}/data/ai-batches/batch-20261212-01/report.json',
      );
      final repDoc = jsonDecode(repFile.readAsStringSync()) as Map<String, dynamic>;
      final repQ1 = Map<String, dynamic>.from(
        (repDoc['questions'] as List).first as Map,
      );
      final repQ2 = Map<String, dynamic>.from(repQ1)
        ..['id'] = 'ai-ba-prof-1-batch2026121201-2'
        ..['taskKey'] = 'ba-prof-1:商管-專-商概-A-1:1';
      repDoc['questions'] = [repQ1, repQ2];
      repDoc['summary'] = {'total': 2, 'evaluated': 2, 'passed': 2, 'flagged': 0, 'error': 0};
      repFile.writeAsStringSync(jsonEncode(repDoc));

      final fieldRes = CiVerifier.verify(repoRoot: dirFieldErr);
      expect(fieldRes.passed, isFalse);
      expect(fieldRes.errors.join('\n'), contains('questionNumber 1 在同檔內重複'));
      expect(fieldRes.errors.join('\n'), contains('topicTag "ba-prof-1-ch01-unknown" 不存在'));

      // 3. Duplicate (subject, year) across two AI files
      final dirDupYear = Directory.systemTemp.createTempSync('ai_batch_civ_dupsy_');
      addTearDown(() => dirDupYear.deleteSync(recursive: true));
      _createCurriculumRepo(dirDupYear);
      _writeValidPublishedAndReport(dirDupYear);
      final firstFile = File(
        '${dirDupYear.path}/data/questions/ba-prof-1/ai-supplement.json',
      );
      File('${dirDupYear.path}/data/questions/ba-prof-1/ai-extra.json')
          .writeAsStringSync(firstFile.readAsStringSync());
      final dupYearRes = CiVerifier.verify(repoRoot: dirDupYear);
      expect(dupYearRes.passed, isFalse);
      expect(dupYearRes.errors.join('\n'), contains('重複的 (subject, year) 組合'));
    });
  });
}
