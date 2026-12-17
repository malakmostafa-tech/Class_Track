import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../quiz/domain/entities/quiz_question.dart';

/// Generates 5 multiple-choice questions for a classroom attendance quiz
/// using the Gemini REST API (`gemini-2.5-flash`), with a deterministic
/// topic-aware local fallback when `GEMINI_API_KEY` is absent or offline.
class AiQuizGeneratorService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  const AiQuizGeneratorService();

  Future<List<QuizQuestion>> generateQuestions({
    required String courseCode,
    required String courseName,
    String topic = '',
  }) async {
    final cleanTopic = topic.trim();
    final subject = cleanTopic.isNotEmpty ? cleanTopic : courseName;

    if (_apiKey.isNotEmpty) {
      try {
        final remote = await _fetchFromGemini(
          courseCode: courseCode,
          courseName: courseName,
          subject: subject,
        );
        if (remote.length == 5) {
          return remote;
        }
      } catch (_) {
        // Fall through to local topic-aware fallback on timeout or network error.
      }
    }

    // Brief simulated delay so the loading sheet renders smoothly offline.
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return _buildLocalFallback(
      courseCode: courseCode,
      courseName: courseName,
      topic: cleanTopic,
    );
  }

  Future<List<QuizQuestion>> _fetchFromGemini({
    required String courseCode,
    required String courseName,
    required String subject,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
    );

    final prompt = '''
Generate exactly 5 concise multiple-choice questions for a university attendance check-in quiz.
Course: $courseCode - $courseName
Topic: $subject

Return ONLY a JSON array of 5 objects, each with:
- "prompt": string (the question)
- "options": array of 4 concise strings
- "correctIndex": integer (0..3)
''';

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.write(
        jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': 0.4,
          },
        }),
      );

      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw HttpException('Gemini API returned ${response.statusCode}');
      }

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
      if (candidates.isEmpty) return const [];

      final content =
          (candidates.first as Map<String, dynamic>)['content']
              as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>? ?? const [];
      if (parts.isEmpty) return const [];

      final text = (parts.first as Map<String, dynamic>)['text']?.toString() ?? '';
      final parsedList = jsonDecode(text) as List<dynamic>;
      return parsedList
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestion.fromJson)
          .take(5)
          .toList();
    } finally {
      client.close(force: true);
    }
  }

  List<QuizQuestion> _buildLocalFallback({
    required String courseCode,
    required String courseName,
    required String topic,
  }) {
    final normalized = '$courseCode $courseName $topic'.toLowerCase();

    if (normalized.contains('stack') ||
        normalized.contains('queue') ||
        normalized.contains('data structure') ||
        normalized.contains('cs201')) {
      return const [
        QuizQuestion(
          prompt: 'Which operation adds an item to the top of a stack?',
          options: ['Pop', 'Push', 'Peek', 'Dequeue'],
          correctIndex: 1,
        ),
        QuizQuestion(
          prompt: 'Which rule determines the removal order in a standard queue?',
          options: [
            'Last-In, First-Out (LIFO)',
            'First-In, First-Out (FIFO)',
            'Priority-based only',
            'Random selection',
          ],
          correctIndex: 1,
        ),
        QuizQuestion(
          prompt: 'What is the worst-case time complexity to access an array element by index?',
          options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'What does the next pointer in a singly linked list reference?',
          options: [
            'The head node',
            'The previous node',
            'The next node',
            'The list length',
          ],
          correctIndex: 2,
        ),
        QuizQuestion(
          prompt: 'Which traversal visits a binary tree level by level?',
          options: [
            'In-order traversal',
            'Post-order traversal',
            'Breadth-first search',
            'Depth-first search',
          ],
          correctIndex: 2,
        ),
      ];
    }

    final label = topic.isNotEmpty ? topic : courseName;
    return [
      QuizQuestion(
        prompt: 'Which concept is central to $label in $courseCode?',
        options: [
          'Core structural principles',
          'Unrelated hardware drivers',
          'Manual printer spooling',
          'Legacy BIOS interrupts',
        ],
        correctIndex: 0,
      ),
      QuizQuestion(
        prompt: 'When analyzing $label, what is the primary goal of optimization?',
        options: [
          'Increase memory leaks',
          'Improve efficiency and correctness',
          'Remove all documentation',
          'Disable error handling',
        ],
        correctIndex: 1,
      ),
      QuizQuestion(
        prompt: 'Which approach best validates solutions in $label?',
        options: [
          'Skipping edge cases',
          'Guessing outputs',
          'Testing with representative inputs',
          'Ignoring constraints',
        ],
        correctIndex: 2,
      ),
      QuizQuestion(
        prompt: 'What is a key trade-off commonly evaluated in $label?',
        options: [
          'Time vs. space complexity',
          'Font size vs. screen brightness',
          'Cable length vs. color',
          'Battery icon vs. volume',
        ],
        correctIndex: 0,
      ),
      QuizQuestion(
        prompt: 'Why is modular design important when applying $label?',
        options: [
          'It prevents code reuse',
          'It makes testing and maintenance easier',
          'It hides all compiler errors',
          'It removes type safety',
        ],
        correctIndex: 1,
      ),
    ];
  }
}
