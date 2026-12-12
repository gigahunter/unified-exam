import 'package:ai_batch_cli/ai_batch_cli.dart';
import 'package:test/test.dart';

void main() {
  group('QuestionDeduplicator & DedupCorpus', () {
    test('detects identical and near-identical paraphrased stems across full/half-width punctuation and whitespace', () {
      const baseStem =
          r'某公司年底應收帳款餘額為 $100,000，備抵損失貸餘 $2,000，若按應收帳款餘額 5% 計提，應認列多少預期信用減損損失？';
      const paraphrasedFullWidth =
          '某公司年底應收帳款餘額為　＄１００，０００，備抵損失貸餘　＄２，０００，若依應收帳款餘額　５％　計提，應認列多少預期信用減損損失？';

      final sim = QuestionDeduplicator.computeStemSimilarity(
        baseStem,
        paraphrasedFullWidth,
      );
      expect(sim, greaterThanOrEqualTo(QuestionDeduplicator.defaultThreshold));

      final corpus = DedupCorpus()..addStem('ba-prof-2', 'ba-prof-2-114-1', baseStem);
      final res = corpus.check('ba-prof-2', paraphrasedFullWidth);
      expect(res.isDuplicate, isTrue);
      expect(res.matchedId, 'ba-prof-2-114-1');
      expect(res.maxSimilarity, greaterThanOrEqualTo(0.72));
    });

    test('allows distinct questions on the same topic with different scenarios or values (< 0.72)', () {
      const existing =
          '下列何者屬於商業會計法規定之流動資產項目，且應於資產負債表中優先列示？';
      const distinctNew =
          '甲企業採用永續盤存制與先進先出法計算期末存貨成本，若本期進貨價格持續上漲，與加權平均法相比將產生何種結果？';

      final corpus = DedupCorpus()..addStem('ba-prof-2', 'ba-prof-2-113-5', existing);
      final res = corpus.check('ba-prof-2', distinctNew);
      expect(res.isDuplicate, isFalse);
      expect(res.maxSimilarity, lessThan(QuestionDeduplicator.defaultThreshold));
    });

    test('handles empty stems, short stems (2-gram), and subject isolation', () {
      expect(QuestionDeduplicator.extractNgrams(''), isEmpty);
      expect(QuestionDeduplicator.extractNgrams('   **__**  '), isEmpty);

      final shortNgrams = QuestionDeduplicator.extractNgrams('何謂邊際效用遞減法則');
      expect(shortNgrams, isNotEmpty);
      expect(shortNgrams.first.length, 2);

      final exactShort = QuestionDeduplicator.computeStemSimilarity('邊際效用', '邊際效用');
      expect(exactShort, 1.0);

      final corpus = DedupCorpus()
        ..addStem('ba-prof-1', 'ba-prof-1-114-1', '企業社會責任之主要內涵為何？');
      final otherSubjectRes = corpus.check('ba-prof-2', '企業社會責任之主要內涵為何？');
      expect(otherSubjectRes.isDuplicate, isFalse);
      expect(otherSubjectRes.maxSimilarity, 0.0);

      final emptyCandidateRes = corpus.check('ba-prof-1', '');
      expect(emptyCandidateRes.isDuplicate, isFalse);
      expect(emptyCandidateRes.maxSimilarity, 0.0);
    });
  });
}
