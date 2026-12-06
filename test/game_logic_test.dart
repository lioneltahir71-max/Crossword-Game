import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:who_asked_that/data/game_data.dart';
import 'package:who_asked_that/engine/crossword.dart';
import 'package:who_asked_that/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('question database has all 11 friends with exact wording', () {
    expect(kQuestions.length, 11);
    expect(kQuestions.map((q) => q.answer).toList(),
        ['NIKHIL', 'ALYYAN', 'SANA', 'NIKKITA', 'NAZIYA', 'MAHEEN', 'PRANAV', 'SAHIL', 'AYAAN', 'MARCAS', 'TAHIR']);
    expect(questionById(11).text, 'Jitni shiddat se reporting karta hai utni shiddat se shaadi karne ka iraada hai?? Kab ka planning hai?');
    expect(kQuestions.fold<int>(0, (a, q) => a + q.answer.length), 62);
    expect(kQuestions.map((q) => q.id).toSet().length, 11);
  });

  test('crossword is valid, connected and conflict-free', () {
    final cw = Crossword.instance; // throws on any layout error
    expect(cw.words.length, 11);
    expect(cw.intersections, 11);
    expect(cw.cells.length, 62 - 11);
    for (final w in cw.words.values) {
      expect(w.cells.map((k) => cw.cells[k]!.ch).join(), w.q.answer);
    }
  });

  group('game flow', () {
    late AppState s;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      s = AppState.instance;
      await s.load();
      s.newGame();
    });

    InputOutcome typeWord(int id, String word) {
      s.selectWord(id);
      var out = InputOutcome.none;
      final cells = s.cw.words[id]!.cells;
      for (var i = 0; i < cells.length; i++) {
        if (s.locked(cells[i])) continue;
        out = s.typeLetter(word[i]);
      }
      return out;
    }

    test('incomplete typing is not wrong; complete wrong answer is', () {
      s.selectWord(1);
      expect(s.typeLetter('X').kind, InputKind.none);
      expect(s.session.wrong, 0);
      final out = typeWord(1, 'XXXXXX');
      expect(out.kind, InputKind.wrong);
      s.applyWrong(out.ids.first);
      expect(s.session.wrong, 1);
    });

    test('correct answer scores once and locks', () {
      final out = typeWord(3, 'SANA');
      expect(out.kind, InputKind.solved);
      expect(s.session.score, 100);
      expect(s.isSolved(3), true);
      s.selectWord(3);
      expect(s.typeLetter('Q').kind, InputKind.none);
      expect(s.session.score, 100);
    });

    test('hint reveals an eligible letter and stores the personal answer', () {
      s.selectWord(6);
      final r = s.useHint('Meri personal answer 😅');
      expect(r, isNotNull);
      expect(s.session.hints.single.answer, 'Meri personal answer 😅');
      expect(s.session.hints.single.friend, 'Maheen');
      expect(s.session.hinted.length, 1);
      // only one hint per question
      expect(s.eligibleHintCells(6), isEmpty);
      expect(s.useHint('second try'), isNull);
      expect(s.hintsLeft, 10);
    });

    test('solving everything completes the game with 1100', () {
      for (final q in kQuestions) {
        if (!s.isSolved(q.id)) typeWord(q.id, q.answer);
      }
      expect(s.allSolved, true);
      expect(s.session.score, 1100);
      s.completeGame();
      expect(s.journey!.stats.solved, 11);
      expect(s.journey!.stats.stars, 3);
    });
  });
}
