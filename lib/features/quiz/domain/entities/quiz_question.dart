/// Represents a single multiple-choice question in an AI-generated or
/// classroom attendance quiz.
class QuizQuestion {
  final String prompt;
  final List<String> options;
  final int correctIndex;

  const QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  String get correctOptionText {
    if (correctIndex >= 0 && correctIndex < options.length) {
      return options[correctIndex];
    }
    return options.isNotEmpty ? options.first : '';
  }

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final options = rawOptions.length >= 4
        ? rawOptions.take(4).toList()
        : [...rawOptions, ...List.filled(4 - rawOptions.length, 'Option')];
    final rawIndex = json['correctIndex'];
    final parsedIndex = rawIndex is int
        ? rawIndex
        : int.tryParse(rawIndex?.toString() ?? '') ?? 0;
    final clampedIndex =
        parsedIndex >= 0 && parsedIndex < options.length ? parsedIndex : 0;

    return QuizQuestion(
      prompt: (json['prompt'] ?? json['question'] ?? 'Question').toString(),
      options: options,
      correctIndex: clampedIndex,
    );
  }
}
