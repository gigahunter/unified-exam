import 'dart:convert';
import 'dart:io';

import 'package:ai_question_validation/ai_question_validation.dart';

import '../ai_batch_cli.dart';

final class CiVerifyResult {
  const CiVerifyResult({
    required this.passed,
    required this.publishedFileCount,
    required this.publishedQuestionCount,
    required this.reportCount,
    required this.errors,
  });

  final bool passed;
  final int publishedFileCount;
  final int publishedQuestionCount;
  final int reportCount;
  final List<String> errors;
}

final class _ReportedQuestionEntry {
  const _ReportedQuestionEntry({
    required this.reportPath,
    required this.record,
  });

  final String reportPath;
  final Map<String, dynamic> record;
}

final class _SubjectCurriculum {
  const _SubjectCurriculum({
    required this.segmentsByChapter,
    required this.kpIds,
  });

  final Map<String, List<String>> segmentsByChapter;
  final Set<String> kpIds;
}

abstract final class CiVerifier {
  static const double defaultMaxSuspiciousRate = 0.25;
  static final RegExp aiQuestionIdRegex = RegExp(
    r'^ai-([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-([a-z0-9]+)-(\d+)$',
  );
  static final RegExp isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static CiVerifyResult verify({
    required Directory repoRoot,
    double maxSuspiciousRate = defaultMaxSuspiciousRate,
  }) {
    final errors = <String>[];
    if (!repoRoot.existsSync()) {
      return CiVerifyResult(
        passed: false,
        publishedFileCount: 0,
        publishedQuestionCount: 0,
        reportCount: 0,
        errors: ['找不到 repoRoot 目錄：${repoRoot.path}'],
      );
    }

    final reportedById = <String, _ReportedQuestionEntry>{};
    var reportCount = 0;

    final batchesDir = Directory('${repoRoot.path}/data/ai-batches');
    if (batchesDir.existsSync()) {
      final reportFiles = batchesDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => _fileName(f) == 'report.json')
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      for (final reportFile in reportFiles) {
        reportCount++;
        final relPath = _relativePath(repoRoot, reportFile);
        final Map<String, dynamic> doc;
        try {
          final decoded = jsonDecode(reportFile.readAsStringSync());
          if (decoded is! Map) {
            errors.add('$relPath：根節點必須為 JSON 物件');
            continue;
          }
          doc = decoded.map((k, v) => MapEntry(k.toString(), v));
        } catch (e) {
          errors.add('$relPath：JSON 解析失敗 ($e)');
          continue;
        }

        _verifyReportSuspiciousRate(
          doc: doc,
          relPath: relPath,
          maxSuspiciousRate: maxSuspiciousRate,
          errors: errors,
        );

        final rawReportQuestions = doc['questions'];
        if (rawReportQuestions != null && rawReportQuestions is! List) {
          errors.add('$relPath：questions 必須為 JSON 陣列');
          continue;
        }
        final questions =
            rawReportQuestions is List ? rawReportQuestions : const <dynamic>[];
        for (final rawQ in questions) {
          if (rawQ is! Map) continue;
          final qMap = rawQ.map((k, v) => MapEntry(k.toString(), v));
          final qId = (qMap['id'] ?? '').toString().trim();
          if (qId.isEmpty) continue;
          if (reportedById.containsKey(qId)) {
            errors.add(
              '批次報告重複發布題目 ID "$qId"：${reportedById[qId]!.reportPath} 與 $relPath',
            );
            continue;
          }
          reportedById[qId] = _ReportedQuestionEntry(
            reportPath: relPath,
            record: qMap,
          );
        }
      }
    }

    var publishedFileCount = 0;
    var publishedQuestionCount = 0;
    final curriculumBySubject = <String, _SubjectCurriculum?>{};
    final seenSubjectYears = <String, String>{};

    final questionsRoot = Directory('${repoRoot.path}/data/questions');
    if (questionsRoot.existsSync()) {
      final aiFiles = questionsRoot
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) {
        final name = _fileName(f);
        return name.startsWith('ai-') && name.endsWith('.json');
      }).toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      for (final file in aiFiles) {
        publishedFileCount++;
        final relPath = _relativePath(repoRoot, file);
        final Map<String, dynamic> doc;
        try {
          final decoded = jsonDecode(file.readAsStringSync());
          if (decoded is! Map) {
            errors.add('$relPath：根節點必須為 JSON 物件');
            continue;
          }
          doc = decoded.map((k, v) => MapEntry(k.toString(), v));
        } catch (e) {
          errors.add('$relPath：JSON 解析失敗 ($e)');
          continue;
        }

        final subject = (doc['subject'] ?? '').toString().trim();
        final folderSubject = _fileName(file.parent);
        if (subject.isEmpty || subject != folderSubject) {
          errors.add(
            '$relPath：subject "$subject" 與目錄名稱 "$folderSubject" 不符',
          );
        }
        if (doc['source'] != 'ai_generated') {
          errors.add('$relPath：source 必須為 "ai_generated"');
        }
        final year = doc['year'];
        if (year is! int || year < 900 || year > 999) {
          errors.add('$relPath：AI 補充題 year 必須介於 900..999（目前：$year）');
        }
        if (subject.isNotEmpty && year is int) {
          final syKey = '$subject#$year';
          final prevPath = seenSubjectYears[syKey];
          if (prevPath != null) {
            errors.add(
              '$relPath：重複的 (subject, year) 組合 ($subject, $year)（已存在於 $prevPath）',
            );
          } else {
            seenSubjectYears[syKey] = relPath;
          }
        }

        _verifyAiProvenance(doc['provenance'], relPath, errors);

        final subjectCurriculum = curriculumBySubject.putIfAbsent(
          subject,
          () => _loadCurriculumChapters(repoRoot, subject),
        );
        if (subjectCurriculum == null) {
          errors.add('$relPath：找不到對應課綱檔 data/curriculum/$subject.json');
          continue;
        }

        final rawQuestions = doc['questions'];
        if (rawQuestions is! List) {
          errors.add('$relPath：questions 必須為 JSON 陣列');
          continue;
        }
        final seenQuestionNumbers = <int>{};
        for (final rawQ in rawQuestions) {
          publishedQuestionCount++;
          if (rawQ is! Map) {
            errors.add('$relPath：題目項目必須為 JSON 物件');
            continue;
          }
          final q = rawQ.map((k, v) => MapEntry(k.toString(), v));
          final qId = (q['id'] ?? '').toString().trim();
          final idMatch = aiQuestionIdRegex.firstMatch(qId);
          if (idMatch == null || idMatch.group(1) != subject) {
            errors.add('$relPath：題目 ID "$qId" 不符合 ai-$subject-<batch>-<num> 格式');
          }
          if ((q['subject'] ?? '').toString().trim() != subject) {
            errors.add(
              '$relPath [$qId]：題目 subject "${q['subject']}" 與檔案 "$subject" 不符',
            );
          }
          if (year is int && q['year'] != year) {
            errors.add(
              '$relPath [$qId]：題目 year "${q['year']}" 與檔案 "$year" 不符',
            );
          }
          final qNum = q['questionNumber'];
          if (qNum is! int || qNum < 1) {
            errors.add('$relPath [$qId]：questionNumber 必須為正整數（目前：$qNum）');
          } else if (!seenQuestionNumbers.add(qNum)) {
            errors.add('$relPath [$qId]：questionNumber $qNum 在同檔內重複');
          }
          if (q['type'] != 'single_choice') {
            errors.add('$relPath [$qId]：type 必須為 single_choice');
          }
          if (q['groupId'] != null) {
            errors.add('$relPath [$qId]：groupId 必須為 null');
          }

          final chapterId = (q['chapterId'] ?? '').toString().trim();
          final segments = subjectCurriculum.segmentsByChapter[chapterId];
          if (segments == null) {
            errors.add(
              '$relPath [$qId]：chapterId "$chapterId" 不存在於 data/curriculum/$subject.json',
            );
          }

          final rawTopicTags = q['topicTags'];
          if (rawTopicTags is! List || rawTopicTags.isEmpty) {
            errors.add('$relPath [$qId]：topicTags 必須為非空知識點清單');
          } else {
            for (final rawTag in rawTopicTags) {
              if (rawTag is! String || rawTag.trim().isEmpty) {
                errors.add('$relPath [$qId]：topicTags 項目必須為非空字串');
              } else if (!subjectCurriculum.kpIds.contains(rawTag)) {
                errors.add(
                  '$relPath [$qId]：topicTag "$rawTag" 不存在於 data/curriculum/$subject.json',
                );
              }
            }
          }

          final publishedAnswer = (q['answer'] ?? '').toString().trim();
          final normPublishedOpts = _normalizeOptions(q['options']);
          if (normPublishedOpts == null) {
            errors.add('$relPath [$qId]：options 必須為物件陣列');
          }

          String? anchorQuote;
          final reportEntry = reportedById[qId];
          if (reportEntry == null) {
            errors.add(
              '$relPath [$qId]：未在 data/ai-batches/**/report.json 中找到對應驗證記錄',
            );
          } else {
            final r = reportEntry.record;
            if (r['status'] != 'passed') {
              errors.add(
                '$relPath [$qId]：報告 ${reportEntry.reportPath} 狀態為 "${r['status']}"，不可發布',
              );
            }
            final verdict = r['verdict'];
            if (verdict is! Map) {
              errors.add(
                '$relPath [$qId]：報告 ${reportEntry.reportPath} 缺少 verdict 物件',
              );
            } else {
              if (verdict['agreed'] != true) {
                errors.add(
                  '$relPath [$qId]：報告 ${reportEntry.reportPath} verdict.agreed 非 true',
                );
              }
              final sg = verdict['structuralGate'];
              if (sg is! Map || sg['passed'] != true) {
                errors.add(
                  '$relPath [$qId]：報告 ${reportEntry.reportPath} structuralGate.passed 非 true',
                );
              }
              anchorQuote = (r['anchorQuote'] ?? verdict['anchorQuote'])
                  ?.toString()
                  .trim();

              final reportedAnswer = (r['answer'] ?? '').toString().trim();
              final pass1Ans = (verdict['pass1Answer'] ?? '').toString().trim();
              final pass2Ans = (verdict['pass2Answer'] ?? '').toString().trim();
              if (publishedAnswer.isEmpty ||
                  reportedAnswer.isEmpty ||
                  pass1Ans.isEmpty ||
                  pass2Ans.isEmpty ||
                  reportedAnswer != publishedAnswer ||
                  pass1Ans != publishedAnswer ||
                  pass2Ans != publishedAnswer) {
                errors.add(
                  '$relPath [$qId]：發布答案 "$publishedAnswer" 與報告/雙趟結論 '
                  '(r=$reportedAnswer, p1=$pass1Ans, p2=$pass2Ans) 不一致',
                );
              }
            }

            final publishedStem = q['stemMd'];
            final reportedStem = r['stemMd'];
            if (publishedStem is! String ||
                reportedStem is! String ||
                publishedStem != reportedStem) {
              errors.add(
                '$relPath [$qId]：發布 stemMd 與報告 ${reportEntry.reportPath} 不一致',
              );
            }

            final normReportedOpts = _normalizeOptions(r['options']);
            if (normPublishedOpts == null ||
                normReportedOpts == null ||
                !_optionsEqual(normPublishedOpts, normReportedOpts)) {
              errors.add(
                '$relPath [$qId]：發布 options 與報告 ${reportEntry.reportPath} 不一致',
              );
            }
          }

          final options = normPublishedOpts ?? const <ValidationOptionInput>[];

          final questionInput = ValidationQuestionInput(
            stemMd: (q['stemMd'] ?? '').toString(),
            options: options,
            answer: publishedAnswer,
            explanationMd: (q['explanationMd'] ?? '').toString(),
            anchorQuote: (anchorQuote == null || anchorQuote.isEmpty)
                ? null
                : anchorQuote,
          );

          for (final msg in BatchSafetyChecks.checkContentSafety(questionInput)) {
            errors.add('$relPath [$qId] 安全檢查失敗：$msg');
          }

          if (segments != null) {
            final gate = StructuralGate.evaluate(
              questionInput,
              groundingSegments: segments,
              hasGrounding: segments.isNotEmpty,
            );
            if (!gate.passed) {
              for (final issue in gate.issues) {
                errors.add(
                  '$relPath [$qId] StructuralGate 違規 (${issue.code.name})：${issue.message}',
                );
              }
            }
          }
        }
      }
    }

    return CiVerifyResult(
      passed: errors.isEmpty,
      publishedFileCount: publishedFileCount,
      publishedQuestionCount: publishedQuestionCount,
      reportCount: reportCount,
      errors: List<String>.unmodifiable(errors),
    );
  }

  static void _verifyReportSuspiciousRate({
    required Map<String, dynamic> doc,
    required String relPath,
    required double maxSuspiciousRate,
    required List<String> errors,
  }) {
    final rawQuestions = doc['questions'];
    final questions = rawQuestions is List ? rawQuestions : const <dynamic>[];
    final summary = doc['summary'] is Map
        ? (doc['summary'] as Map).map((k, v) => MapEntry(k.toString(), v))
        : null;

    var passed = 0;
    var flagged = 0;
    var error = 0;
    for (final rawQ in questions) {
      if (rawQ is! Map) continue;
      final status = (rawQ['status'] ?? '').toString().trim();
      if (status == 'passed') passed++;
      if (status == 'flagged') flagged++;
      if (status == 'error') error++;
    }
    final evaluated = passed + flagged + error;
    final rate = evaluated > 0 ? (flagged + error) / evaluated : 0.0;
    var exceeded = false;
    if (evaluated > 0 && rate > maxSuspiciousRate) {
      exceeded = true;
      errors.add(
        '$relPath：整批可疑率 ${(rate * 100).toStringAsFixed(2)}% '
        '($flagged flagged + $error error / $evaluated evaluated) '
        '超過門檻 ${(maxSuspiciousRate * 100).toStringAsFixed(2)}%',
      );
    }

    if (summary != null) {
      final sPassed = (summary['passed'] as num?)?.toInt();
      final sFlagged = (summary['flagged'] as num?)?.toInt() ?? 0;
      final sError = (summary['error'] as num?)?.toInt() ?? 0;
      final sEvaluated = sPassed != null
          ? (sPassed + sFlagged + sError)
          : ((summary['evaluated'] as num?)?.toInt() ?? 0);
      final double sRate;
      if (sEvaluated > 0) {
        sRate = (sFlagged + sError) / sEvaluated;
        if (!exceeded && sRate > maxSuspiciousRate) {
          errors.add(
            '$relPath：summary 可疑率 ${(sRate * 100).toStringAsFixed(2)}% '
            '($sFlagged flagged + $sError error / $sEvaluated evaluated) '
            '超過門檻 ${(maxSuspiciousRate * 100).toStringAsFixed(2)}%',
          );
        }
      } else {
        sRate = (summary['suspiciousRate'] as num?)?.toDouble() ?? 0.0;
      }

      final rawDeclaredRate = summary['suspiciousRate'];
      if (rawDeclaredRate != null) {
        if (rawDeclaredRate is! num) {
          errors.add('$relPath：summary.suspiciousRate 必須為數字');
        } else {
          final declaredRate = rawDeclaredRate.toDouble();
          if (!exceeded && declaredRate > maxSuspiciousRate) {
            errors.add(
              '$relPath：summary.suspiciousRate ${(declaredRate * 100).toStringAsFixed(2)}% '
              '超過門檻 ${(maxSuspiciousRate * 100).toStringAsFixed(2)}%',
            );
          }
          final expectedRate = evaluated > 0 ? rate : sRate;
          if ((evaluated > 0 || sEvaluated > 0) &&
              (declaredRate - expectedRate).abs() > 1e-6) {
            errors.add(
              '$relPath：summary.suspiciousRate ($declaredRate) 與重算可疑率 ($expectedRate) 不一致',
            );
          }
        }
      }
    }
  }

  static void _verifyAiProvenance(
    dynamic rawProvenance,
    String relPath,
    List<String> errors,
  ) {
    if (rawProvenance is! Map) {
      errors.add('$relPath：缺少 provenance 物件');
      return;
    }
    final prov = rawProvenance.map((k, v) => MapEntry(k.toString(), v));
    for (final field in const [
      'model',
      'specVersion',
      'pipelineVersion',
      'curriculumIndexVersion',
    ]) {
      final val = (prov[field] ?? '').toString().trim();
      if (val.isEmpty) {
        errors.add('$relPath：provenance.$field 不可為空');
      }
    }
    final retrievedAt = (prov['retrievedAt'] ?? '').toString().trim();
    if (!isoDateRegex.hasMatch(retrievedAt)) {
      errors.add('$relPath：provenance.retrievedAt 必須為 YYYY-MM-DD（目前：$retrievedAt）');
    }
  }

  static List<ValidationOptionInput>? _normalizeOptions(dynamic raw) {
    if (raw is! List) return null;
    final result = <ValidationOptionInput>[];
    for (final item in raw) {
      if (item is! Map) return null;
      result.add(
        ValidationOptionInput(
          key: (item['key'] ?? '').toString().trim(),
          textMd: (item['textMd'] ?? '').toString(),
        ),
      );
    }
    return result;
  }

  static bool _optionsEqual(
    List<ValidationOptionInput> a,
    List<ValidationOptionInput> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].key != b[i].key || a[i].textMd != b[i].textMd) {
        return false;
      }
    }
    return true;
  }

  static _SubjectCurriculum? _loadCurriculumChapters(
    Directory repoRoot,
    String subject,
  ) {
    final file = File('${repoRoot.path}/data/curriculum/$subject.json');
    if (!file.existsSync()) return null;
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! Map) return null;
    final segmentsByChapter = <String, List<String>>{};
    final kpIds = <String>{};
    for (final rawCh in decoded['chapters'] as List<dynamic>? ?? const []) {
      if (rawCh is! Map) continue;
      final chapterId = (rawCh['id'] ?? '').toString().trim();
      if (chapterId.isEmpty) continue;
      final summaryMd = (rawCh['summaryMd'] ?? '').toString().trim();
      final segments = <String>[
        if (summaryMd.isNotEmpty) summaryMd,
      ];
      for (final rawKp in rawCh['knowledgePoints'] as List<dynamic>? ?? const []) {
        if (rawKp is! Map) continue;
        final kpId = (rawKp['id'] ?? '').toString().trim();
        if (kpId.isNotEmpty) kpIds.add(kpId);
        final contentMd = (rawKp['contentMd'] ?? '').toString().trim();
        if (contentMd.isNotEmpty) segments.add(contentMd);
      }
      segmentsByChapter[chapterId] = List<String>.unmodifiable(segments);
    }
    return _SubjectCurriculum(
      segmentsByChapter: segmentsByChapter,
      kpIds: Set<String>.unmodifiable(kpIds),
    );
  }

  static String _fileName(FileSystemEntity entity) {
    final segments = entity.uri.pathSegments.where((s) => s.isNotEmpty).toList();
    return segments.isEmpty ? '' : segments.last;
  }

  static String _relativePath(Directory root, File file) {
    final normRoot = root.path.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final normFile = file.path.replaceAll('\\', '/');
    if (normFile.startsWith('$normRoot/')) {
      return normFile.substring(normRoot.length + 1);
    }
    return normFile;
  }
}
