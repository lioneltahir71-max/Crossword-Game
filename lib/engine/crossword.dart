import '../data/game_data.dart';

class Cell {
  final int r;
  final int c;
  final String ch;
  final List<int> words = [];
  Cell(this.r, this.c, this.ch);
  String get key => '$r,$c';
}

class Word {
  final Question q;
  final List<String> cells;
  Word(this.q, this.cells);
  int get id => q.id;
  bool get across => q.across;
}

/// Builds and validates the crossword once. Throws StateError on any
/// conflicting letter, accidental word, or disconnected section.
class Crossword {
  final Map<String, Cell> cells = {};
  final Map<int, Word> words = {};

  /// cell key -> question number printed in that tile
  final Map<String, int> starts = {};

  Crossword._();

  static final Crossword instance = Crossword._build();

  factory Crossword._build() {
    final cw = Crossword._();
    for (final q in kQuestions) {
      final keys = <String>[];
      for (var i = 0; i < q.answer.length; i++) {
        final r = q.across ? q.row : q.row + i;
        final c = q.across ? q.col + i : q.col;
        if (r < 0 || c < 0 || r >= kRows || c >= kCols) {
          throw StateError('Word ${q.answer} leaves the grid');
        }
        final key = '$r,$c';
        final cell = cw.cells.putIfAbsent(key, () => Cell(r, c, q.answer[i]));
        if (cell.ch != q.answer[i]) {
          throw StateError('Letter conflict at $key (${cell.ch} vs ${q.answer[i]})');
        }
        cell.words.add(q.id);
        keys.add(key);
      }
      if (cw.starts.containsKey(keys.first)) {
        throw StateError('Two questions start at ${keys.first}');
      }
      cw.starts[keys.first] = q.id;
      cw.words[q.id] = Word(q, keys);
    }
    cw._validate();
    return cw;
  }

  bool has(int r, int c) => cells.containsKey('$r,$c');

  void _validate() {
    for (final cell in cells.values) {
      final hRun = has(cell.r, cell.c - 1) || has(cell.r, cell.c + 1);
      final vRun = has(cell.r - 1, cell.c) || has(cell.r + 1, cell.c);
      final dirs = cell.words.map((id) => words[id]!.across).toSet();
      if (hRun && !dirs.contains(true)) throw StateError('Accidental across word at ${cell.key}');
      if (vRun && !dirs.contains(false)) throw StateError('Accidental down word at ${cell.key}');
      if (cell.words.length > 2) throw StateError('Too many words at ${cell.key}');
    }
    final seen = <int>{kQuestions.first.id};
    final stack = <int>[kQuestions.first.id];
    while (stack.isNotEmpty) {
      final w = stack.removeLast();
      for (final k in words[w]!.cells) {
        for (final o in cells[k]!.words) {
          if (seen.add(o)) stack.add(o);
        }
      }
    }
    if (seen.length != kQuestions.length) throw StateError('Crossword is not fully connected');
  }

  int get intersections => cells.values.where((c) => c.words.length == 2).length;
}
