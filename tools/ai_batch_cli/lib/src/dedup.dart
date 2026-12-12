import 'package:ai_question_validation/ai_question_validation.dart';

import 'coverage_planner.dart';

final class DedupCheckResult {
  const DedupCheckResult({
    required this.isDuplicate,
    required this.maxSimilarity,
    this.matchedId,
  });

  final bool isDuplicate;
  final double maxSimilarity;
  final String? matchedId;
}

abstract final class QuestionDeduplicator {
  static const double defaultThreshold = 0.72;
  static const int shortStemRuneThreshold = 18;

  static Set<String> extractNgrams(String rawText) {
    final normalized =
        ValidationTextNormalizer.normalizeForMatch(rawText).toLowerCase();
    if (normalized.isEmpty) {
      return const {};
    }
    final runes = normalized.runes.toList(growable: false);
    final n = runes.length < shortStemRuneThreshold ? 2 : 3;
    if (runes.length <= n) {
      return {normalized};
    }

    final ngrams = <String>{};
    for (var i = 0; i <= runes.length - n; i++) {
      ngrams.add(String.fromCharCodes(runes, i, i + n));
    }
    return ngrams;
  }

  static double jaccardSimilarity(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) {
      return 0.0;
    }
    final smaller = a.length <= b.length ? a : b;
    final larger = a.length <= b.length ? b : a;
    var intersection = 0;
    for (final gram in smaller) {
      if (larger.contains(gram)) {
        intersection++;
      }
    }
    if (intersection == 0) {
      return 0.0;
    }
    final union = a.length + b.length - intersection;
    return union == 0 ? 0.0 : intersection / union;
  }

  static double computeStemSimilarity(String stemA, String stemB) {
    return jaccardSimilarity(extractNgrams(stemA), extractNgrams(stemB));
  }
}

final class DedupCorpus {
  final Map<String, List<({String id, Set<String> ngrams})>> _entriesBySubject =
      {};

  void addExistingSamples(
    String subject,
    Iterable<ExistingQuestionSample> samples,
  ) {
    for (final sample in samples) {
      addStem(subject, sample.id, sample.stemMd);
    }
  }

  void addStem(String subject, String id, String stemMd) {
    final ngrams = QuestionDeduplicator.extractNgrams(stemMd);
    if (ngrams.isEmpty) return;
    _entriesBySubject.putIfAbsent(subject, () => []).add((
      id: id,
      ngrams: ngrams,
    ));
  }

  DedupCheckResult check(
    String subject,
    String candidateStemMd, {
    double threshold = QuestionDeduplicator.defaultThreshold,
  }) {
    final candidateNgrams = QuestionDeduplicator.extractNgrams(candidateStemMd);
    if (candidateNgrams.isEmpty) {
      return const DedupCheckResult(isDuplicate: false, maxSimilarity: 0.0);
    }

    final entries = _entriesBySubject[subject];
    if (entries == null || entries.isEmpty) {
      return const DedupCheckResult(isDuplicate: false, maxSimilarity: 0.0);
    }

    var bestSim = 0.0;
    String? bestId;
    for (final entry in entries) {
      final sim = QuestionDeduplicator.jaccardSimilarity(
        candidateNgrams,
        entry.ngrams,
      );
      if (sim > bestSim) {
        bestSim = sim;
        bestId = entry.id;
      }
    }

    return DedupCheckResult(
      isDuplicate: bestSim >= threshold,
      maxSimilarity: bestSim,
      matchedId: bestId,
    );
  }
}
