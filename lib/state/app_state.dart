import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_data.dart';
import '../engine/crossword.dart';

class HintRecord {
  final int questionId;
  final String question;
  final String friend;
  final String answer; // Armaan's exact personal answer
  final String letter;
  final int row;
  final int col;
  final int index; // position inside the friend's name
  final int order;

  HintRecord({
    required this.questionId,
    required this.question,
    required this.friend,
    required this.answer,
    required this.letter,
    required this.row,
    required this.col,
    required this.index,
    required this.order,
  });

  Map<String, dynamic> toJson() => {
        'qid': questionId, 'question': question, 'friend': friend, 'answer': answer,
        'letter': letter, 'row': row, 'col': col, 'index': index, 'order': order,
      };

  factory HintRecord.fromJson(Map<String, dynamic> j) => HintRecord(
        questionId: j['qid'] as int,
        question: j['question'] as String,
        friend: j['friend'] as String,
        answer: j['answer'] as String,
        letter: j['letter'] as String,
        row: j['row'] as int,
        col: j['col'] as int,
        index: j['index'] as int,
        order: j['order'] as int,
      );
}

class GameSession {
  Map<String, String> entries = {};
  List<int> solved = [];
  Set<String> hinted = {};
  List<HintRecord> hints = [];
  int score = 0;
  int wrong = 0;
  int streak = 0;
  int bestStreak = 0;
  double time = 0; // active gameplay seconds
  int sel = kQuestions.first.id;
  int cur = 0;
  bool completed = false;

  bool get hasProgress => !completed && (solved.isNotEmpty || entries.isNotEmpty);

  Map<String, dynamic> toJson() => {
        'entries': entries, 'solved': solved, 'hinted': hinted.toList(),
        'hints': hints.map((h) => h.toJson()).toList(), 'score': score, 'wrong': wrong,
        'streak': streak, 'bestStreak': bestStreak, 'time': time, 'sel': sel, 'cur': cur,
        'completed': completed,
      };

  static GameSession fromJson(Map<String, dynamic> j) {
    final s = GameSession();
    s.entries = Map<String, String>.from(j['entries'] as Map);
    s.solved = List<int>.from(j['solved'] as List);
    s.hinted = Set<String>.from(j['hinted'] as List);
    s.hints = (j['hints'] as List).map((e) => HintRecord.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    s.score = j['score'] as int;
    s.wrong = j['wrong'] as int;
    s.streak = j['streak'] as int;
    s.bestStreak = j['bestStreak'] as int;
    s.time = (j['time'] as num).toDouble();
    s.sel = j['sel'] as int;
    s.cur = j['cur'] as int;
    s.completed = j['completed'] as bool;
    return s;
  }
}

class JourneyStats {
  final int solved, score, wrong, hints, bestStreak, timeSeconds, best;
  const JourneyStats({
    required this.solved, required this.score, required this.wrong, required this.hints,
    required this.bestStreak, required this.timeSeconds, required this.best,
  });
  Map<String, dynamic> toJson() => {
        'solved': solved, 'score': score, 'wrong': wrong, 'hints': hints,
        'bestStreak': bestStreak, 'time': timeSeconds, 'best': best,
      };
  factory JourneyStats.fromJson(Map<String, dynamic> j) => JourneyStats(
        solved: j['solved'] as int, score: j['score'] as int, wrong: j['wrong'] as int,
        hints: j['hints'] as int, bestStreak: j['bestStreak'] as int,
        timeSeconds: j['time'] as int, best: j['best'] as int,
      );

  /// Documented star rule:
  ///  3 stars: no hints and at most 2 wrong attempts
  ///  2 stars: at most 3 hints and at most 6 wrong attempts
  ///  1 star : everything else (puzzle completed)
  int get stars {
    if (hints == 0 && wrong <= 2) return 3;
    if (hints <= 3 && wrong <= 6) return 2;
    return 1;
  }

  String get achievement => const {3: 'BEST FRIEND DETECTIVE', 2: 'FRIENDSHIP EXPERT', 1: 'SQUAD EXPLORER'}[stars]!;
}

class Journey {
  final JourneyStats stats;
  final List<HintRecord> hints;
  final int completedAt;
  String? experience;
  final bool sample; // true only for debug preview data

  Journey({required this.stats, required this.hints, required this.completedAt, this.experience, this.sample = false});

  Map<String, dynamic> toJson() => {
        'stats': stats.toJson(), 'hints': hints.map((h) => h.toJson()).toList(),
        'completedAt': completedAt, 'experience': experience,
      };
  factory Journey.fromJson(Map<String, dynamic> j) => Journey(
        stats: JourneyStats.fromJson(Map<String, dynamic>.from(j['stats'] as Map)),
        hints: (j['hints'] as List).map((e) => HintRecord.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        completedAt: j['completedAt'] as int,
        experience: j['experience'] as String?,
      );
}

enum InputKind { none, wrong, solved }

class InputOutcome {
  final InputKind kind;
  final List<int> ids;
  const InputOutcome(this.kind, [this.ids = const []]);
  static const none = InputOutcome(InputKind.none);
}

/// Central game + persistence controller.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  final Crossword cw = Crossword.instance;
  late SharedPreferences _prefs;

  bool sound = true;
  bool music = true;
  bool tutorialDone = false;
  int best = 0;
  GameSession session = GameSession();
  Journey? journey;
  String expDraft = '';
  String? tweet;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    sound = _prefs.getBool('sound') ?? true;
    music = _prefs.getBool('music') ?? true;
    tutorialDone = _prefs.getBool('tutorialDone') ?? false;
    best = _prefs.getInt('best') ?? 0;
    expDraft = _prefs.getString('expDraft') ?? '';
    tweet = _prefs.getString('tweet');
    try {
      final g = _prefs.getString('game');
      if (g != null) session = GameSession.fromJson(Map<String, dynamic>.from(jsonDecode(g) as Map));
    } catch (_) {
      session = GameSession();
    }
    try {
      final j = _prefs.getString('journey');
      if (j != null) journey = Journey.fromJson(Map<String, dynamic>.from(jsonDecode(j) as Map));
    } catch (_) {
      journey = null;
    }
  }

  void saveSettings() {
    _prefs.setBool('sound', sound);
    _prefs.setBool('music', music);
    _prefs.setBool('tutorialDone', tutorialDone);
    _prefs.setInt('best', best);
    notifyListeners();
  }

  void saveGame() => _prefs.setString('game', jsonEncode(session.toJson()));

  void saveJourney() {
    if (journey == null || journey!.sample) return;
    _prefs.setString('journey', jsonEncode(journey!.toJson()));
  }

  void saveDraft(String t) {
    expDraft = t;
    _prefs.setString('expDraft', t);
  }

  void saveTweet(String t) {
    tweet = t;
    _prefs.setString('tweet', t);
  }

  void newGame() {
    session = GameSession();
    saveGame();
    notifyListeners();
  }

  // ---------------- Crossword logic ----------------
  Word get selWord => cw.words[session.sel]!;
  bool isSolved(int id) => session.solved.contains(id);
  bool locked(String k) => cw.cells[k]!.words.any(isSolved) || session.hinted.contains(k);
  bool cellSolved(String k) => cw.cells[k]!.words.any(isSolved);

  int nextFree(int id, int from) {
    final c = cw.words[id]!.cells;
    for (var i = from; i < c.length; i++) {
      if (!locked(c[i])) return i;
    }
    for (var i = 0; i < c.length; i++) {
      if (!locked(c[i]) && session.entries[c[i]] == null) return i;
    }
    for (var i = 0; i < c.length; i++) {
      if (!locked(c[i])) return i;
    }
    return from.clamp(0, c.length - 1);
  }

  String? get activeCell => isSolved(session.sel) ? null : selWord.cells[session.cur];

  void selectWord(int id, [int? cur]) {
    session.sel = id;
    session.cur = cur ?? nextFree(id, 0);
    if (locked(selWord.cells[session.cur])) session.cur = nextFree(id, session.cur);
    saveGame();
    notifyListeners();
  }

  String? _lastTap;
  void tapCell(String k) {
    final ids = cw.cells[k]!.words;
    int id;
    if (ids.length == 2 && ids.contains(session.sel) && _lastTap == k) {
      id = ids.firstWhere((x) => x != session.sel);
    } else if (ids.contains(session.sel)) {
      id = session.sel;
    } else {
      final dir = selWord.across;
      id = ids.firstWhere((x) => cw.words[x]!.across == dir, orElse: () => ids.first);
    }
    _lastTap = k;
    final idx = cw.words[id]!.cells.indexOf(k);
    session.sel = id;
    session.cur = locked(k) ? nextFree(id, idx) : idx;
    saveGame();
    notifyListeners();
  }

  void moveQuestion(int dir) {
    var id = session.sel;
    final n = kQuestions.length;
    for (var i = 0; i < n; i++) {
      id = ((id - 1 + dir + n) % n) + 1;
      if (!isSolved(id) || session.solved.length == n) break;
    }
    selectWord(id);
  }

  InputOutcome typeLetter(String ch) {
    if (isSolved(session.sel)) return InputOutcome.none;
    final w = selWord;
    var i = session.cur;
    if (locked(w.cells[i])) i = nextFree(session.sel, i);
    final k = w.cells[i];
    if (locked(k)) return InputOutcome.none;
    session.entries[k] = ch;
    var n = i + 1;
    while (n < w.cells.length && locked(w.cells[n])) {
      n++;
    }
    session.cur = n < w.cells.length ? n : i;
    final out = _checkAfter(k);
    saveGame();
    notifyListeners();
    return out;
  }

  void backspace() {
    if (isSolved(session.sel)) return;
    final w = selWord;
    final i = session.cur;
    if (session.entries[w.cells[i]] != null && !locked(w.cells[i])) {
      session.entries.remove(w.cells[i]);
    } else {
      var p = i - 1;
      while (p >= 0 && locked(w.cells[p])) {
        p--;
      }
      if (p >= 0) {
        session.entries.remove(w.cells[p]);
        session.cur = p;
      }
    }
    saveGame();
    notifyListeners();
  }

  bool _full(int id) => cw.words[id]!.cells.every((k) => session.entries[k] != null);
  bool _right(int id) => cw.words[id]!.cells.every((k) => session.entries[k] == cw.cells[k]!.ch);

  /// Only a COMPLETE incorrect answer in the selected word counts as wrong.
  InputOutcome _checkAfter(String k) {
    final solvedNow = <int>[];
    for (final id in cw.cells[k]!.words) {
      if (isSolved(id) || !_full(id)) continue;
      if (_right(id)) {
        solvedNow.add(id);
      } else if (id == session.sel) {
        return InputOutcome(InputKind.wrong, [id]);
      }
    }
    if (solvedNow.isEmpty) return InputOutcome.none;
    for (final id in solvedNow) {
      if (session.solved.contains(id)) continue; // no duplicate rewards
      session.solved.add(id);
      session.score += AppConfig.pointsPerAnswer;
      session.streak++;
      if (session.streak > session.bestStreak) session.bestStreak = session.streak;
    }
    return InputOutcome(InputKind.solved, solvedNow);
  }

  /// Called after the wrong-answer shake finishes.
  void applyWrong(int id) {
    session.wrong++;
    session.streak = 0;
    for (final k in cw.words[id]!.cells) {
      if (!locked(k)) session.entries.remove(k);
    }
    session.cur = nextFree(id, 0);
    saveGame();
    notifyListeners();
  }

  void advanceToUnsolved() {
    var id = session.sel;
    for (var n = 0; n < kQuestions.length; n++) {
      id = (id % kQuestions.length) + 1;
      if (!isSolved(id)) break;
    }
    selectWord(id);
  }

  // ---------------- Hints ----------------
  /// Rule: exactly ONE hint per question (11 in total).
  bool hintUsed(int id) => session.hints.any((h) => h.questionId == id);
  int get hintsLeft => kQuestions.length - session.hints.length;

  List<String> eligibleHintCells(int id) {
    if (isSolved(id) || hintUsed(id)) return const [];
    return cw.words[id]!.cells.where((k) => !locked(k) && session.entries[k] != cw.cells[k]!.ch).toList();
  }

  /// Returns (revealedKey, outcome) or null if nothing eligible.
  (String, InputOutcome)? useHint(String personalAnswer) {
    final id = session.sel;
    final el = eligibleHintCells(id);
    if (el.isEmpty) return null;
    final k = el.firstWhere((x) => session.entries[x] == null, orElse: () => el.first);
    final cell = cw.cells[k]!;
    session.entries[k] = cell.ch;
    session.hinted.add(k);
    final q = questionById(id);
    session.hints.add(HintRecord(
      questionId: id, question: q.text, friend: q.name, answer: personalAnswer, letter: cell.ch,
      row: cell.r, col: cell.c, index: cw.words[id]!.cells.indexOf(k), order: session.hints.length + 1,
    ));
    session.cur = nextFree(id, session.cur);
    final out = _checkAfter(k);
    saveGame();
    notifyListeners();
    return (k, out);
  }

  // ---------------- Completion ----------------
  bool get allSolved => session.solved.length == kQuestions.length;

  void completeGame() {
    session.completed = true;
    if (session.score > best) best = session.score;
    journey = Journey(
      stats: JourneyStats(
        solved: session.solved.length, score: session.score, wrong: session.wrong,
        hints: session.hints.length, bestStreak: session.bestStreak,
        timeSeconds: session.time.round(), best: best,
      ),
      hints: List.of(session.hints),
      completedAt: DateTime.now().millisecondsSinceEpoch,
    );
    saveSettings();
    saveGame();
    saveJourney();
    notifyListeners();
  }

  void submitExperience(String text) {
    journey?.experience = text;
    saveJourney();
    notifyListeners();
  }

  String tweetText() {
    final hasExp = journey?.experience?.trim().isNotEmpty ?? false;
    return 'Just completed ${AppConfig.gameTitle} — a birthday surprise created by my X friends! ❤️\n\n'
        '11 questions, countless memories and a little test of how well I know my people. 👀\n\n'
        '${hasExp ? "Here's my result, completed crossword and experience!" : "Here's my result and completed crossword!"}\n\n'
        'Thank you for making my birthday special. 🫂\n\n${AppConfig.birthdayPage}';
  }

  // ---------------- Debug-only sample data ----------------
  Journey sampleJourney() => Journey(
        sample: true,
        stats: JourneyStats(solved: 11, score: 1100, wrong: 3, hints: 2, bestStreak: 6, timeSeconds: 742, best: best > 1100 ? best : 1100),
        hints: [
          HintRecord(questionId: 3, question: questionById(3).text, friend: 'Sana', answer: 'SAMPLE: Aaj ka din bahut accha tha ❤️', letter: 'S', row: 6, col: 7, index: 0, order: 1),
          HintRecord(questionId: 7, question: questionById(7).text, friend: 'Pranav', answer: 'SAMPLE: Mera naam 😂', letter: 'P', row: 4, col: 10, index: 0, order: 2),
        ],
        completedAt: DateTime.now().millisecondsSinceEpoch,
        experience: 'SAMPLE TEXT — Yaar ye game dekh ke dil khush ho gaya! 🥹\nHar question padh ke hasi bhi aayi aur purani yaadein bhi.\n\nThank you sabko ❤️🫂',
      );
}
