enum Mood {
  happy('happy', 'Feliz', '😀'),
  sad('sad', 'Triste', '😢'),
  neutral('neutral', 'Neutro', '😐'),
  anxious('anxious', 'Ansioso', '😟');

  const Mood(this.storageValue, this.label, this.emoji);

  final String storageValue;
  final String label;
  final String emoji;

  static Mood fromStorageValue(String value) {
    return Mood.values.firstWhere((mood) => mood.storageValue == value);
  }
}

class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.date,
    required this.mood,
    this.note,
  });

  final String id;
  final DateTime date;
  final Mood mood;
  final String? note;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'mood': mood.storageValue,
      'note': note,
    };
  }

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      mood: Mood.fromStorageValue(json['mood'] as String),
      note: json['note'] as String?,
    );
  }

  static String idForDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static bool isOnSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}
