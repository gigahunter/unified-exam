import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:ai_question_validation/ai_question_validation.dart';

import 'exporter.dart';

final class CodeExclusionConfig {
  const CodeExclusionConfig({
    this.excludedCodes = const {},
    this.excludedReasons = const {},
    this.downweightPenalties = const {},
  });

  final Set<String> excludedCodes;
  final Map<String, String> excludedReasons;
  final Map<String, int> downweightPenalties;

  static CodeExclusionConfig load(File? file) {
    if (file == null || !file.existsSync()) {
      return const CodeExclusionConfig();
    }
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! Map<String, dynamic>) {
      return const CodeExclusionConfig();
    }

    final excluded = <String>{};
    final reasons = <String, String>{};
    for (final item in decoded['excluded'] as List<dynamic>? ?? const []) {
      if (item is Map) {
        final code = (item['code'] ?? '').toString().trim();
        if (code.isNotEmpty) {
          excluded.add(code);
          final reason = (item['reason'] ?? '').toString().trim();
          if (reason.isNotEmpty) {
            reasons[code] = reason;
          }
        }
      } else if (item is String && item.trim().isNotEmpty) {
        excluded.add(item.trim());
      }
    }

    final penalties = <String, int>{};
    for (final item in decoded['downweighted'] as List<dynamic>? ?? const []) {
      if (item is Map) {
        final code = (item['code'] ?? '').toString().trim();
        final penalty = (item['bucketPenalty'] as num?)?.toInt() ?? 2;
        if (code.isNotEmpty && penalty > 0) {
          penalties[code] = penalty;
        }
      }
    }

    return CodeExclusionConfig(
      excludedCodes: Set<String>.unmodifiable(excluded),
      excludedReasons: Map<String, String>.unmodifiable(reasons),
      downweightPenalties: Map<String, int>.unmodifiable(penalties),
    );
  }
}

final class ExistingQuestionSample {
  const ExistingQuestionSample({
    required this.id,
    required this.subject,
    required this.year,
    required this.source,
    required this.type,
    required this.chapterId,
    required this.topicTags,
    required this.tcteLearningCodes,
    required this.stemMd,
    required this.options,
    required this.answer,
    required this.explanationMd,
  });

  final String id;
  final String subject;
  final int year;
  final String source;
  final String type;
  final String chapterId;
  final List<String> topicTags;
  final List<String> tcteLearningCodes;
  final String stemMd;
  final List<ValidationOptionInput> options;
  final String answer;
  final String explanationMd;
}

final class GenerationTarget {
  const GenerationTarget({
    required this.taskKey,
    required this.subject,
    required this.tcteCode,
    required this.officialText,
    required this.hierarchyPath,
    required this.curriculumIndexVersion,
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterSummaryMd,
    required this.kpId,
    required this.kpTitle,
    required this.kpContentMd,
    required this.chapterKpIds,
    required this.chapterGroundingSegments,
    required this.existingCount,
    required this.gapBucket,
    required this.slotIndex,
  });

  final String taskKey;
  final String subject;
  final String tcteCode;
  final String officialText;
  final List<String> hierarchyPath;
  final String curriculumIndexVersion;
  final String chapterId;
  final String chapterTitle;
  final String chapterSummaryMd;
  final String kpId;
  final String kpTitle;
  final String kpContentMd;
  final List<String> chapterKpIds;
  final List<String> chapterGroundingSegments;
  final int existingCount;
  final int gapBucket;
  final int slotIndex;

  Map<String, dynamic> toJson() => {
        'taskKey': taskKey,
        'subject': subject,
        'tcteCode': tcteCode,
        'officialText': officialText,
        'hierarchyPath': hierarchyPath,
        'curriculumIndexVersion': curriculumIndexVersion,
        'chapterId': chapterId,
        'chapterTitle': chapterTitle,
        'kpId': kpId,
        'kpTitle': kpTitle,
        'existingCount': existingCount,
        'gapBucket': gapBucket,
        'slotIndex': slotIndex,
      };
}

final class CoveragePlanResult {
  const CoveragePlanResult({
    required this.targets,
    required this.existingQuestionsBySubject,
    required this.totalCodesBySubject,
    required this.excludedCountBySubject,
    required this.curriculumIndexVersionBySubject,
  });

  final List<GenerationTarget> targets;
  final Map<String, List<ExistingQuestionSample>> existingQuestionsBySubject;
  final Map<String, int> totalCodesBySubject;
  final Map<String, int> excludedCountBySubject;
  final Map<String, String> curriculumIndexVersionBySubject;
}

final class _KpCandidate {
  const _KpCandidate({
    required this.chapterId,
    required this.chapterTitle,
    required this.chapterSummaryMd,
    required this.kpId,
    required this.kpTitle,
    required this.kpContentMd,
    required this.chapterKpIds,
    required this.chapterGroundingSegments,
  });

  final String chapterId;
  final String chapterTitle;
  final String chapterSummaryMd;
  final String kpId;
  final String kpTitle;
  final String kpContentMd;
  final List<String> chapterKpIds;
  final List<String> chapterGroundingSegments;
}

final class _CodeCandidatePool {
  _CodeCandidatePool({
    required this.subject,
    required this.tcteCode,
    required this.officialText,
    required this.hierarchyPath,
    required this.curriculumIndexVersion,
    required this.kps,
    required this.existingCount,
    required this.maxTargetCount,
    required this.penalty,
    this.chapterId,
  }) : projectedCount = existingCount;

  final String subject;
  final String? chapterId;
  final String tcteCode;
  final String officialText;
  final List<String> hierarchyPath;
  final String curriculumIndexVersion;
  final List<_KpCandidate> kps;
  final int existingCount;
  final int maxTargetCount;
  final int penalty;

  int projectedCount;
  int nextSlotIndex = 0;

  int computeGapBucket(int count) {
    final base = count == 0 ? 0 : (count <= 2 ? 1 : 2);
    return base + penalty;
  }

  _KpCandidate kpForSlot(int slot) => kps[slot % kps.length];
}

abstract final class CoveragePlanner {
  static const int minSubstantialContentChars = 20;

  static CoveragePlanResult plan({
    required Directory repoRoot,
    File? exclusionsFile,
    String? subjectFilter,
    String? chapterFilter,
    int? maxQuestions,
    int maxPerCode = 3,
    bool includeCovered = false,
    String? excludeBatchToken,
  }) {
    if (subjectFilter != null && subjectFilter.trim().isNotEmpty) {
      BatchExporter.validateSubjectSlug(subjectFilter.trim());
    }

    final parsedChapters = chapterFilter
        ?.split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final chapterFilters =
        (parsedChapters == null || parsedChapters.isEmpty) ? null : parsedChapters;
    final normalizedExcludeToken = excludeBatchToken?.trim();

    final resolvedExclusions = exclusionsFile ??
        File('${repoRoot.path}/tools/ai_batch_cli/config/code_exclusions.json');
    final exclusions = CodeExclusionConfig.load(resolvedExclusions);

    final subjects = _resolveSubjects(repoRoot, subjectFilter);
    final existingQuestionsBySubject = <String, List<ExistingQuestionSample>>{};
    final totalCodesBySubject = <String, int>{};
    final excludedCountBySubject = <String, int>{};
    final curriculumIndexVersionBySubject = <String, String>{};
    final pools = <_CodeCandidatePool>[];

    for (final subject in subjects) {
      final indexFile = File('${repoRoot.path}/data/curriculum-index/$subject.json');
      final curriculumFile = File('${repoRoot.path}/data/curriculum/$subject.json');
      if (!indexFile.existsSync() || !curriculumFile.existsSync()) {
        continue;
      }

      final indexDoc =
          jsonDecode(indexFile.readAsStringSync()) as Map<String, dynamic>;
      final indexGeneration =
          (indexDoc['curriculumGeneration'] ?? '108').toString().trim();
      final indexProv = indexDoc['provenance'] as Map<String, dynamic>?;
      final indexRetrievedAt =
          (indexProv?['retrievedAt'] ?? '').toString().trim();
      final indexVersion = indexRetrievedAt.isNotEmpty
          ? '$indexGeneration@$indexRetrievedAt'
          : indexGeneration;
      curriculumIndexVersionBySubject[subject] = indexVersion;

      final curriculumDoc =
          jsonDecode(curriculumFile.readAsStringSync()) as Map<String, dynamic>;
      final kpsByCode = _loadKpsByCode(
        curriculumDoc,
        chapterFilters: chapterFilters,
      );

      final existingSamples = _loadExistingQuestions(repoRoot, subject);
      existingQuestionsBySubject[subject] = existingSamples;

      final excludePrefix =
          (normalizedExcludeToken != null && normalizedExcludeToken.isNotEmpty)
              ? 'ai-$subject-$normalizedExcludeToken-'
              : null;

      final codeCounts = <String, int>{};
      final chapterCounts = <String, int>{};
      for (final q in existingSamples) {
        if (excludePrefix != null && q.id.startsWith(excludePrefix)) {
          continue;
        }
        for (final code in q.tcteLearningCodes) {
          codeCounts[code] = (codeCounts[code] ?? 0) + 1;
        }
        if (q.chapterId.isNotEmpty) {
          chapterCounts[q.chapterId] = (chapterCounts[q.chapterId] ?? 0) + 1;
        }
      }

      final entries = indexDoc['entries'] as List<dynamic>? ?? const [];
      totalCodesBySubject[subject] = entries.length;
      var excludedCount = 0;
      final addedCodePools = <String>{};
      final indexEntriesByCode = <String, Map<String, dynamic>>{};

      for (final rawEntry in entries) {
        if (rawEntry is! Map<String, dynamic>) continue;
        final code = (rawEntry['code'] ?? '').toString().trim();
        if (code.isEmpty) continue;
        if (exclusions.excludedCodes.contains(code)) {
          excludedCount++;
          continue;
        }
        indexEntriesByCode[code] = rawEntry;

        final matchingKps = kpsByCode[code];
        if (matchingKps == null || matchingKps.isEmpty) {
          continue;
        }
        matchingKps.sort((a, b) => a.kpId.compareTo(b.kpId));

        final existingCount = codeCounts[code] ?? 0;
        if (!includeCovered && existingCount >= maxPerCode) {
          continue;
        }

        addedCodePools.add(code);
        pools.add(
          _CodeCandidatePool(
            subject: subject,
            tcteCode: code,
            officialText: (rawEntry['officialText'] ?? '').toString().trim(),
            hierarchyPath: (rawEntry['hierarchyPath'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(growable: false),
            curriculumIndexVersion: indexVersion,
            kps: matchingKps,
            existingCount: existingCount,
            maxTargetCount: maxPerCode,
            penalty: exclusions.downweightPenalties[code] ?? 0,
          ),
        );
      }

      for (final rawCh in curriculumDoc['chapters'] as List<dynamic>? ?? const []) {
        if (rawCh is! Map<String, dynamic>) continue;
        final chapterId = (rawCh['id'] ?? '').toString().trim();
        if (chapterId.isEmpty) continue;
        if (chapterFilters != null && !chapterFilters.contains(chapterId)) {
          continue;
        }
        final chCount = chapterCounts[chapterId] ?? 0;
        if (chCount != 0 && (chapterFilters == null || chCount >= maxPerCode)) {
          continue;
        }

        final kpsByCodeForChapter = _extractChapterKpsByCode(rawCh);
        for (final entry in kpsByCodeForChapter.entries) {
          final code = entry.key;
          final rawEntry = indexEntriesByCode[code];
          if (rawEntry == null) continue;
          final kpsForCode = entry.value;
          if (kpsForCode.isEmpty) continue;

          final existingCodeCount = codeCounts[code] ?? 0;
          if (!addedCodePools.contains(code) ||
              (chCount == 0 && existingCodeCount > 0)) {
            kpsForCode.sort((a, b) => a.kpId.compareTo(b.kpId));
            pools.add(
              _CodeCandidatePool(
                subject: subject,
                chapterId: chapterId,
                tcteCode: code,
                officialText: (rawEntry['officialText'] ?? '').toString().trim(),
                hierarchyPath:
                    (rawEntry['hierarchyPath'] as List<dynamic>? ?? const [])
                        .map((e) => e.toString())
                        .toList(growable: false),
                curriculumIndexVersion: indexVersion,
                kps: kpsForCode,
                existingCount: chCount,
                maxTargetCount: math.max(maxPerCode, kpsForCode.length),
                penalty: exclusions.downweightPenalties[code] ?? 0,
              ),
            );
          }
        }
      }

      excludedCountBySubject[subject] = excludedCount;
    }

    final targets = <GenerationTarget>[];
    final targetLimit = maxQuestions;

    while (targetLimit == null || targets.length < targetLimit) {
      final eligible = pools
          .where((p) => includeCovered || p.projectedCount < p.maxTargetCount)
          .toList(growable: false);
      if (eligible.isEmpty) break;

      eligible.sort((a, b) {
        final bucketA = a.computeGapBucket(a.projectedCount);
        final bucketB = b.computeGapBucket(b.projectedCount);
        final byBucket = bucketA.compareTo(bucketB);
        if (byBucket != 0) return byBucket;
        final byCount = a.projectedCount.compareTo(b.projectedCount);
        if (byCount != 0) return byCount;
        final bySubject = a.subject.compareTo(b.subject);
        if (bySubject != 0) return bySubject;
        final byCode = a.tcteCode.compareTo(b.tcteCode);
        if (byCode != 0) return byCode;
        final byChapter = (a.chapterId ?? '').compareTo(b.chapterId ?? '');
        if (byChapter != 0) return byChapter;
        return a.kpForSlot(a.nextSlotIndex).kpId.compareTo(
              b.kpForSlot(b.nextSlotIndex).kpId,
            );
      });

      final pool = eligible.first;
      final slot = pool.nextSlotIndex++;
      final kp = pool.kpForSlot(slot);
      final gapBucket = pool.computeGapBucket(pool.projectedCount);
      final taskKey = pool.chapterId != null
          ? '${pool.subject}:${pool.chapterId}:${pool.tcteCode}:$slot'
          : '${pool.subject}:${pool.tcteCode}:$slot';
      targets.add(
        GenerationTarget(
          taskKey: taskKey,
          subject: pool.subject,
          tcteCode: pool.tcteCode,
          officialText: pool.officialText,
          hierarchyPath: pool.hierarchyPath,
          curriculumIndexVersion: pool.curriculumIndexVersion,
          chapterId: kp.chapterId,
          chapterTitle: kp.chapterTitle,
          chapterSummaryMd: kp.chapterSummaryMd,
          kpId: kp.kpId,
          kpTitle: kp.kpTitle,
          kpContentMd: kp.kpContentMd,
          chapterKpIds: kp.chapterKpIds,
          chapterGroundingSegments: kp.chapterGroundingSegments,
          existingCount: pool.existingCount,
          gapBucket: gapBucket,
          slotIndex: slot,
        ),
      );
      pool.projectedCount++;
    }

    return CoveragePlanResult(
      targets: List<GenerationTarget>.unmodifiable(targets),
      existingQuestionsBySubject: existingQuestionsBySubject,
      totalCodesBySubject: totalCodesBySubject,
      excludedCountBySubject: excludedCountBySubject,
      curriculumIndexVersionBySubject: curriculumIndexVersionBySubject,
    );
  }

  static List<String> _resolveSubjects(Directory repoRoot, String? filter) {
    if (filter != null && filter.trim().isNotEmpty) {
      return [filter.trim()];
    }
    final subjectsFile = File('${repoRoot.path}/data/subjects.json');
    if (subjectsFile.existsSync()) {
      final doc = jsonDecode(subjectsFile.readAsStringSync());
      if (doc is Map<String, dynamic>) {
        final list = doc['subjects'] as List<dynamic>? ?? const [];
        final slugs = list
            .whereType<Map>()
            .map((m) => (m['slug'] ?? '').toString().trim())
            .where((s) => s.isNotEmpty)
            .toList(growable: false);
        if (slugs.isNotEmpty) return slugs;
      }
    }
    final indexDir = Directory('${repoRoot.path}/data/curriculum-index');
    if (!indexDir.existsSync()) return const [];
    final slugs = indexDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
        .toList()
      ..sort();
    return slugs;
  }

  static Map<String, List<_KpCandidate>> _loadKpsByCode(
    Map<String, dynamic> curriculumDoc, {
    Set<String>? chapterFilters,
  }) {
    final result = <String, List<_KpCandidate>>{};
    for (final rawCh in curriculumDoc['chapters'] as List<dynamic>? ?? const []) {
      if (rawCh is! Map<String, dynamic>) continue;
      final chapterId = (rawCh['id'] ?? '').toString().trim();
      if (chapterFilters != null && !chapterFilters.contains(chapterId)) {
        continue;
      }
      final chapterMap = _extractChapterKpsByCode(rawCh);
      for (final entry in chapterMap.entries) {
        result.putIfAbsent(entry.key, () => []).addAll(entry.value);
      }
    }
    return result;
  }

  static Map<String, List<_KpCandidate>> _extractChapterKpsByCode(
    Map<String, dynamic> rawCh,
  ) {
    final result = <String, List<_KpCandidate>>{};
    final chapterId = (rawCh['id'] ?? '').toString().trim();
    final chapterTitle = (rawCh['title'] ?? '').toString().trim();
    final summaryMd = (rawCh['summaryMd'] ?? '').toString().trim();
    final kps = rawCh['knowledgePoints'] as List<dynamic>? ?? const [];

    final segments = <String>[
      if (summaryMd.isNotEmpty) summaryMd,
    ];
    final chapterKpIds = <String>[];
    for (final rawKp in kps) {
      if (rawKp is! Map<String, dynamic>) continue;
      final kpId = (rawKp['id'] ?? '').toString().trim();
      final content = (rawKp['contentMd'] ?? '').toString().trim();
      if (kpId.isNotEmpty) chapterKpIds.add(kpId);
      if (content.isNotEmpty) segments.add(content);
    }

    final immutableSegments = List<String>.unmodifiable(segments);
    final immutableKpIds = List<String>.unmodifiable(chapterKpIds);

    for (final rawKp in kps) {
      if (rawKp is! Map<String, dynamic>) continue;
      final kpId = (rawKp['id'] ?? '').toString().trim();
      final kpTitle = (rawKp['title'] ?? '').toString().trim();
      final kpContentMd = (rawKp['contentMd'] ?? '').toString().trim();
      if (kpId.isEmpty || kpContentMd.length < minSubstantialContentChars) {
        continue;
      }
      final candidate = _KpCandidate(
        chapterId: chapterId,
        chapterTitle: chapterTitle,
        chapterSummaryMd: summaryMd,
        kpId: kpId,
        kpTitle: kpTitle,
        kpContentMd: kpContentMd,
        chapterKpIds: immutableKpIds,
        chapterGroundingSegments: immutableSegments,
      );
      for (final rawCode in rawKp['tcteCodes'] as List<dynamic>? ?? const []) {
        final code = rawCode.toString().trim();
        if (code.isNotEmpty) {
          result.putIfAbsent(code, () => []).add(candidate);
        }
      }
    }
    return result;
  }

  static List<ExistingQuestionSample> _loadExistingQuestions(
    Directory repoRoot,
    String subject,
  ) {
    final dir = Directory('${repoRoot.path}/data/questions/$subject');
    if (!dir.existsSync()) return const [];
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    final samples = <ExistingQuestionSample>[];
    for (final file in files) {
      final doc = jsonDecode(file.readAsStringSync());
      if (doc is! Map<String, dynamic>) continue;
      final fileYear = (doc['year'] as num?)?.toInt() ?? 0;
      final rawFileSource = (doc['source'] ?? 'official').toString().trim();
      final fileSource = rawFileSource.isEmpty ? 'official' : rawFileSource;
      for (final rawQ in doc['questions'] as List<dynamic>? ?? const []) {
        if (rawQ is! Map<String, dynamic>) continue;
        if (rawQ['isDeprecated'] == true) continue;
        final rawQuestionSource = (rawQ['source'] ?? fileSource).toString().trim();
        final questionSource =
            rawQuestionSource.isEmpty ? fileSource : rawQuestionSource;
        final options = <ValidationOptionInput>[];
        for (final rawOpt in rawQ['options'] as List<dynamic>? ?? const []) {
          if (rawOpt is Map<String, dynamic>) {
            options.add(
              ValidationOptionInput(
                key: (rawOpt['key'] ?? '').toString().trim(),
                textMd: (rawOpt['textMd'] ?? '').toString(),
              ),
            );
          }
        }
        samples.add(
          ExistingQuestionSample(
            id: (rawQ['id'] ?? '').toString().trim(),
            subject: (rawQ['subject'] ?? subject).toString().trim(),
            year: (rawQ['year'] as num?)?.toInt() ?? fileYear,
            source: questionSource,
            type: (rawQ['type'] ?? 'single_choice').toString().trim(),
            chapterId: (rawQ['chapterId'] ?? '').toString().trim(),
            topicTags: (rawQ['topicTags'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(growable: false),
            tcteLearningCodes:
                (rawQ['tcteLearningCodes'] as List<dynamic>? ?? const [])
                    .map((e) => e.toString())
                    .toList(growable: false),
            stemMd: (rawQ['stemMd'] ?? '').toString(),
            options: List<ValidationOptionInput>.unmodifiable(options),
            answer: (rawQ['answer'] ?? '').toString().trim(),
            explanationMd: (rawQ['explanationMd'] ?? '').toString(),
          ),
        );
      }
    }
    return List<ExistingQuestionSample>.unmodifiable(samples);
  }
}
