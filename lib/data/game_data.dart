/// SINGLE QUESTION DATABASE — used by gameplay, hints, reveal, review,
/// results and every exported poster. Edit here and it updates everywhere.
library;

class Question {
  final int id;
  final String name;
  final String answer;
  final String text;
  final String pfp; // asset file name in assets/pfp/ (without extension)
  final int row;
  final int col;
  final bool across;

  const Question({
    required this.id,
    required this.name,
    required this.answer,
    required this.text,
    required this.pfp,
    required this.row,
    required this.col,
    required this.across,
  });

  String get pfpAsset => 'assets/pfp/$pfp.jpg';
}

/// Deterministic, validated 11x11 layout (see Crossword.build() for checks).
const int kRows = 11;
const int kCols = 11;

const List<Question> kQuestions = [
  Question(id: 1, name: 'Nikhil', answer: 'NIKHIL', pfp: 'nikhil', row: 0, col: 6, across: false,
      text: 'Which female member of the Banters do you miss the most?'),
  Question(id: 2, name: 'Alyyan', answer: 'ALYYAN', pfp: 'alyyan', row: 10, col: 4, across: true,
      text: 'Happy Birthday Vivian ki GC kbb janaa hai dubara 👀😹'),
  Question(id: 3, name: 'Sana', answer: 'SANA', pfp: 'sana', row: 6, col: 7, across: true,
      text: '"How was your day"'),
  Question(id: 4, name: 'Nikkita', answer: 'NIKKITA', pfp: 'nikkita', row: 8, col: 4, across: true,
      text: 'Who in your friend circle knows you the best?'),
  Question(id: 5, name: 'Naziya', answer: 'NAZIYA', pfp: 'naziya', row: 5, col: 8, across: false,
      text: 'What makes u laugh most ?'),
  Question(id: 6, name: 'Maheen', answer: 'MAHEEN', pfp: 'maheen', row: 0, col: 1, across: true,
      text: 'If your dreams were a reflection of your subconscious, what do you think yours would reveal?'),
  Question(id: 7, name: 'Pranav', answer: 'PRANAV', pfp: 'pranav', row: 4, col: 10, across: false,
      text: 'Armaan, here’s my question: What is something that belongs to you, but other people use it more than you do? 👀'),
  Question(id: 8, name: 'Sahil', answer: 'SAHIL', pfp: 'sahil', row: 4, col: 3, across: true,
      text: 'Armaan bhai aapko apni GC ke kisi ek member ko 24 hours ke liye block karna pade, toh woh kaun hoga? 😂'),
  Question(id: 9, name: 'Ayaan', answer: 'AYAAN', pfp: 'ayaan', row: 4, col: 4, across: false,
      text: 'Armaan tu Ek Baat Bata tune Twitter per bahan jyada banai ya girlfriend'),
  Question(id: 10, name: 'Marcas', answer: 'MARCAS', pfp: 'marcas', row: 6, col: 0, across: true,
      text: 'bhai tu twitter pe khandan kaise bana leta hai kahi bhen tho kahi bhai mil jayenge'),
  Question(id: 11, name: 'Tahir', answer: 'TAHIR', pfp: 'tahir', row: 5, col: 1, across: false,
      text: 'Jitni shiddat se reporting karta hai utni shiddat se shaadi karne ka iraada hai?? Kab ka planning hai?'),
];

Question questionById(int id) => kQuestions.firstWhere((q) => q.id == id);

class AppConfig {
  static const String gameTitle = 'WHO ASKED THAT ARMAAN?';
  static const String subtitle = "ARMAAN'S BIRTHDAY SPECIAL";
  static const String birthdayPage = '@HBDARMAAN';

  /// Paste the original birthday puzzle post URL here (https://x.com/...).
  /// The "Open Birthday Post" button stays hidden while this is empty/invalid.
  static const String originalPostUrl = '';

  static const String creditPrefix = 'Designed & Developed by ';
  static const String creditName = 'TAHIR';

  static const int pointsPerAnswer = 100;

  static bool get hasValidPostUrl =>
      RegExp(r'^https://(x|twitter)\.com/').hasMatch(originalPostUrl);
}
