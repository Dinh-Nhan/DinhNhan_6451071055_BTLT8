/// Word model – maps to `dictionary` SQLite table.
class Word {
  final int? id;
  final String word;
  final String meaning;

  const Word({this.id, required this.word, required this.meaning});

  Map<String, dynamic> toMap() => {'id': id, 'word': word, 'meaning': meaning};

  factory Word.fromMap(Map<String, dynamic> m) => Word(
        id: m['id'] as int?,
        word: m['word'] as String,
        meaning: m['meaning'] as String,
      );

  factory Word.fromJson(Map<String, dynamic> j) => Word(
        word: j['word'] as String,
        meaning: j['meaning'] as String,
      );
}
