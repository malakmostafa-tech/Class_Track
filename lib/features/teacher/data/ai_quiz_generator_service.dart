import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../quiz/domain/entities/quiz_question.dart';

/// Identifies which engine produced the generated quiz questions.
enum AiQuizSource {
  groq,
  gemini,
  localFallback;

  String get label => switch (this) {
        AiQuizSource.groq => 'Groq AI',
        AiQuizSource.gemini => 'Gemini AI',
        AiQuizSource.localFallback => 'Offline fallback',
      };
}

/// Result returned by [AiQuizGeneratorService.generateQuiz] including
/// provenance metadata so the UI can show whether live AI or fallback ran.
class AiQuizGenerationResult {
  final List<QuizQuestion> questions;
  final AiQuizSource source;
  final String model;
  final int latencyMs;
  final String? fallbackReason;

  const AiQuizGenerationResult({
    required this.questions,
    required this.source,
    required this.model,
    required this.latencyMs,
    this.fallbackReason,
  });

  bool get isLiveAi => source != AiQuizSource.localFallback;
}

/// Minimal HTTP response wrapper to keep [AiQuizGeneratorService] testable
/// without extra packages.
class AiHttpResponse {
  final int statusCode;
  final String body;

  const AiHttpResponse({
    required this.statusCode,
    required this.body,
  });
}

/// Injectable POST transport for unit and widget tests.
typedef AiHttpPost = Future<AiHttpResponse> Function(
  Uri uri, {
  required Map<String, String> headers,
  required String body,
  required Duration timeout,
});

/// Generates 5 multiple-choice questions for a classroom attendance quiz.
///
/// Tries configured free AI providers in order:
/// 1. **Groq** (`openai/gpt-oss-20b`, retrying with `openai/gpt-oss-120b`)
/// 2. **Gemini** (`gemini-2.5-flash`, retrying with `gemini-2.5-flash-lite`)
/// 3. Deterministic topic-aware local fallback with a clear [AiQuizGenerationResult.fallbackReason].
class AiQuizGeneratorService {
  static const String _envGroqApiKey = String.fromEnvironment('GROQ_API_KEY');
  static const String _envGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _envGroqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'openai/gpt-oss-20b',
  );
  static const String _envGeminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  static const String _fallbackGroqModel = 'openai/gpt-oss-120b';
  static const String _fallbackGeminiModel = 'gemini-2.5-flash-lite';
  static const int _requiredQuestionCount = 5;

  final String? groqApiKey;
  final String? geminiApiKey;
  final String? groqModel;
  final String? geminiModel;
  final Duration fallbackDelay;
  final AiHttpPost? httpPost;

  const AiQuizGeneratorService({
    this.groqApiKey,
    this.geminiApiKey,
    this.groqModel,
    this.geminiModel,
    this.fallbackDelay = const Duration(milliseconds: 250),
    this.httpPost,
  });

  String get _resolvedGroqKey => (groqApiKey ?? _envGroqApiKey).trim();
  String get _resolvedGeminiKey => (geminiApiKey ?? _envGeminiApiKey).trim();
  String get _resolvedGroqModel {
    final value = (groqModel ?? _envGroqModel).trim();
    return value.isNotEmpty ? value : 'openai/gpt-oss-20b';
  }

  String get _resolvedGeminiModel {
    final value = (geminiModel ?? _envGeminiModel).trim();
    return value.isNotEmpty ? value : 'gemini-2.5-flash';
  }

  bool get hasLiveProvider =>
      _resolvedGroqKey.isNotEmpty || _resolvedGeminiKey.isNotEmpty;

  String get configuredProviderLabel {
    if (_resolvedGroqKey.isNotEmpty) return 'Groq AI';
    if (_resolvedGeminiKey.isNotEmpty) return 'Gemini AI';
    return 'Offline Mode';
  }

  /// Backward-compatible wrapper returning only the 5 generated questions.
  Future<List<QuizQuestion>> generateQuestions({
    required String courseCode,
    required String courseName,
    String topic = '',
  }) async {
    final result = await generateQuiz(
      courseCode: courseCode,
      courseName: courseName,
      topic: topic,
    );
    return result.questions;
  }

  /// Generates 5 MCQs and reports which provider answered, latency, and any
  /// fallback reason if remote providers were unconfigured or failed.
  Future<AiQuizGenerationResult> generateQuiz({
    required String courseCode,
    required String courseName,
    String topic = '',
  }) async {
    final stopwatch = Stopwatch()..start();
    final cleanTopic = topic.trim();
    final subject = cleanTopic.isNotEmpty ? cleanTopic : courseName;
    final errors = <String>[];

    if (_resolvedGroqKey.isNotEmpty) {
      final groqModels = <String>[
        _resolvedGroqModel,
        if (_resolvedGroqModel != _fallbackGroqModel) _fallbackGroqModel,
      ];
      for (final model in groqModels) {
        try {
          final questions = await _fetchFromGroq(
            model: model,
            courseCode: courseCode,
            courseName: courseName,
            subject: subject,
          );
          stopwatch.stop();
          return AiQuizGenerationResult(
            questions: questions,
            source: AiQuizSource.groq,
            model: model,
            latencyMs: stopwatch.elapsedMilliseconds,
          );
        } catch (e) {
          errors.add('Groq ($model): ${_summarizeError(e)}');
        }
      }
    }

    if (_resolvedGeminiKey.isNotEmpty) {
      final geminiModels = <String>[
        _resolvedGeminiModel,
        if (_resolvedGeminiModel != _fallbackGeminiModel) _fallbackGeminiModel,
      ];
      for (final model in geminiModels) {
        try {
          final questions = await _fetchFromGemini(
            model: model,
            courseCode: courseCode,
            courseName: courseName,
            subject: subject,
          );
          stopwatch.stop();
          return AiQuizGenerationResult(
            questions: questions,
            source: AiQuizSource.gemini,
            model: model,
            latencyMs: stopwatch.elapsedMilliseconds,
          );
        } catch (e) {
          errors.add('Gemini ($model): ${_summarizeError(e)}');
        }
      }
    }

    if (fallbackDelay > Duration.zero) {
      await Future<void>.delayed(fallbackDelay);
    }
    stopwatch.stop();

    final fallbackReason = !hasLiveProvider
        ? 'No API key configured (pass GROQ_API_KEY or GEMINI_API_KEY).'
        : errors.join(' | ');

    return AiQuizGenerationResult(
      questions: _buildLocalFallback(
        courseCode: courseCode,
        courseName: courseName,
        topic: cleanTopic,
      ),
      source: AiQuizSource.localFallback,
      model: 'local-deterministic',
      latencyMs: stopwatch.elapsedMilliseconds,
      fallbackReason: fallbackReason,
    );
  }

  Future<List<QuizQuestion>> _fetchFromGroq({
    required String model,
    required String courseCode,
    required String courseName,
    required String subject,
  }) async {
    final uri = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
    final payload = jsonEncode({
      'model': model,
      'temperature': 0.4,
      'response_format': {'type': 'json_object'},
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a university instructor generating attendance check-in quizzes. '
              'Respond ONLY with a valid JSON object matching this exact schema: '
              '{"questions":[{"prompt":"string","options":["A","B","C","D"],"correctIndex":0}]}. '
              'Generate exactly 5 concise multiple-choice questions with 4 distinct options each '
              'and correctIndex between 0 and 3. Match the language of the topic/course.',
        },
        {
          'role': 'user',
          'content': _buildUserPrompt(
            courseCode: courseCode,
            courseName: courseName,
            subject: subject,
          ),
        },
      ],
    });

    final post = httpPost ?? _defaultHttpPost;
    final response = await post(
      uri,
      headers: {
        'Authorization': 'Bearer $_resolvedGroqKey',
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: payload,
      timeout: const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw HttpException(
        _formatHttpError(response.statusCode, response.body),
        uri: uri,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) {
      throw const FormatException('Empty choices array from Groq.');
    }
    final message =
        (choices.first as Map<String, dynamic>)['message']
            as Map<String, dynamic>?;
    final text = message?['content']?.toString() ?? '';
    return parseQuestionsPayload(text);
  }

  Future<List<QuizQuestion>> _fetchFromGemini({
    required String model,
    required String courseCode,
    required String courseName,
    required String subject,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final payload = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'text': _buildUserPrompt(
                courseCode: courseCode,
                courseName: courseName,
                subject: subject,
              ),
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.4,
        'thinkingConfig': {'thinkingBudget': 0},
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'questions': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'prompt': {'type': 'STRING'},
                  'options': {
                    'type': 'ARRAY',
                    'items': {'type': 'STRING'},
                  },
                  'correctIndex': {'type': 'INTEGER'},
                },
                'required': ['prompt', 'options', 'correctIndex'],
              },
            },
          },
          'required': ['questions'],
        },
      },
    });

    final post = httpPost ?? _defaultHttpPost;
    final response = await post(
      uri,
      headers: {
        'x-goog-api-key': _resolvedGeminiKey,
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: payload,
      timeout: const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw HttpException(
        _formatHttpError(response.statusCode, response.body),
        uri: uri,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw const FormatException('Empty candidates array from Gemini.');
    }

    final content =
        (candidates.first as Map<String, dynamic>)['content']
            as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? const [];
    if (parts.isEmpty) {
      throw const FormatException('Empty content parts from Gemini.');
    }

    final text =
        (parts.first as Map<String, dynamic>)['text']?.toString() ?? '';
    return parseQuestionsPayload(text);
  }

  String _buildUserPrompt({
    required String courseCode,
    required String courseName,
    required String subject,
  }) {
    return '''
Generate exactly 5 concise, accurate multiple-choice questions for a university attendance check-in quiz.
Course: $courseCode - $courseName
Topic: $subject
Language: Match the language of the topic (or course name if no topic is given).

Return ONLY JSON matching:
{"questions":[{"prompt":"...","options":["...","...","...","..."],"correctIndex":0}]}
''';
  }

  /// Parses raw model output into exactly 5 validated [QuizQuestion] items.
  ///
  /// Handles markdown code fences and both top-level JSON arrays and wrapper
  /// objects keyed by `questions`, `items`, or `quiz`.
  static List<QuizQuestion> parseQuestionsPayload(String rawText) {
    final cleaned = _stripCodeFences(rawText);
    if (cleaned.isEmpty) {
      throw const FormatException('Model returned an empty response.');
    }

    final decoded = jsonDecode(cleaned);
    List<dynamic>? rawList;
    if (decoded is List<dynamic>) {
      rawList = decoded;
    } else if (decoded is Map<String, dynamic>) {
      for (final key in const ['questions', 'items', 'quiz']) {
        final candidate = decoded[key];
        if (candidate is List<dynamic>) {
          rawList = candidate;
          break;
        }
      }
    }

    if (rawList == null) {
      throw const FormatException(
        'Response JSON does not contain a questions array.',
      );
    }

    final parsed = <QuizQuestion>[];
    for (final entry in rawList) {
      if (entry is! Map<String, dynamic>) continue;
      final prompt =
          (entry['prompt'] ?? entry['question'] ?? '').toString().trim();
      final rawOptions = (entry['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final distinctOptions = rawOptions.toSet();
      if (prompt.isEmpty || distinctOptions.length < 2) continue;
      parsed.add(QuizQuestion.fromJson(entry));
    }

    if (parsed.length < _requiredQuestionCount) {
      throw const FormatException('Expected 5 valid quiz questions.');
    }

    return parsed.take(_requiredQuestionCount).toList(growable: false);
  }

  static String _stripCodeFences(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      if (firstNewline != -1) {
        trimmed = trimmed.substring(firstNewline + 1);
      } else {
        trimmed = trimmed.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '');
      }
      if (trimmed.endsWith('```')) {
        trimmed = trimmed.substring(0, trimmed.length - 3);
      }
      trimmed = trimmed.trim();
    }
    return trimmed;
  }

  static String _formatHttpError(int statusCode, String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic> && error['message'] != null) {
          final msg = error['message'].toString().trim();
          if (msg.isNotEmpty) {
            final short = msg.length > 100 ? '${msg.substring(0, 100)}...' : msg;
            return 'HTTP $statusCode ($short)';
          }
        }
      }
    } catch (_) {
      // Ignore non-JSON error payloads.
    }
    return 'HTTP $statusCode';
  }

  static String _summarizeError(Object error) {
    if (error is TimeoutException) return 'timeout';
    if (error is HttpException) return error.message;
    if (error is FormatException) return error.message;
    return error.runtimeType.toString();
  }

  static Future<AiHttpResponse> _defaultHttpPost(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.postUrl(uri).timeout(timeout);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));

      final response = await request.close().timeout(timeout);
      final responseBody = await response.transform(utf8.decoder).join();
      return AiHttpResponse(
        statusCode: response.statusCode,
        body: responseBody,
      );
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
          prompt:
              'What is the worst-case time complexity to access an array element by index?',
          options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt:
              'What does the next pointer in a singly linked list reference?',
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

    if (normalized.contains('database') ||
        normalized.contains('sql') ||
        normalized.contains('dbms') ||
        normalized.contains('cs202')) {
      return const [
        QuizQuestion(
          prompt: 'Which SQL clause filters rows before grouping?',
          options: ['HAVING', 'WHERE', 'ORDER BY', 'GROUP BY'],
          correctIndex: 1,
        ),
        QuizQuestion(
          prompt: 'Which key uniquely identifies each row in a relational table?',
          options: ['Foreign key', 'Composite index', 'Primary key', 'View'],
          correctIndex: 2,
        ),
        QuizQuestion(
          prompt: 'What does ACID stand for in database transactions?',
          options: [
            'Atomicity, Consistency, Isolation, Durability',
            'Access, Caching, Indexing, Delivery',
            'Availability, Concurrency, Integrity, Distribution',
            'Array, Column, Index, Document',
          ],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'Which JOIN returns only rows matching in both tables?',
          options: ['LEFT JOIN', 'RIGHT JOIN', 'FULL OUTER JOIN', 'INNER JOIN'],
          correctIndex: 3,
        ),
        QuizQuestion(
          prompt: 'What is the main goal of database normalization?',
          options: [
            'Increase duplicate data',
            'Reduce redundancy and update anomalies',
            'Disable foreign key constraints',
            'Eliminate all indexes',
          ],
          correctIndex: 1,
        ),
      ];
    }

    if (normalized.contains('network') ||
        normalized.contains('tcp') ||
        normalized.contains('http') ||
        normalized.contains('dns')) {
      return const [
        QuizQuestion(
          prompt: 'Which protocol translates domain names into IP addresses?',
          options: ['DHCP', 'DNS', 'FTP', 'SMTP'],
          correctIndex: 1,
        ),
        QuizQuestion(
          prompt: 'At which OSI layer does IP routing operate?',
          options: ['Physical', 'Data Link', 'Network', 'Application'],
          correctIndex: 2,
        ),
        QuizQuestion(
          prompt: 'Which transport protocol guarantees ordered delivery?',
          options: ['TCP', 'UDP', 'ICMP', 'ARP'],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'Which HTTP status code indicates a successful request?',
          options: ['200', '301', '404', '500'],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'What is the purpose of TLS/HTTPS?',
          options: [
            'Compress images automatically',
            'Encrypt traffic and authenticate servers',
            'Assign local MAC addresses',
            'Replace DNS resolution',
          ],
          correctIndex: 1,
        ),
      ];
    }

    if (normalized.contains('flutter') ||
        normalized.contains('dart') ||
        normalized.contains('mobile') ||
        normalized.contains('bloc')) {
      return const [
        QuizQuestion(
          prompt: 'Which widget rebuilds when a Cubit emits a new state?',
          options: ['Container', 'BlocBuilder', 'SizedBox', 'Navigator'],
          correctIndex: 1,
        ),
        QuizQuestion(
          prompt: 'Where should side effects like SnackBars be handled in BLoC?',
          options: ['BlocListener', 'build() directly', 'Entity class', 'pubspec.yaml'],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'Which method cleans up controllers inside a StatefulWidget?',
          options: ['initState()', 'build()', 'dispose()', 'didUpdateWidget()'],
          correctIndex: 2,
        ),
        QuizQuestion(
          prompt: 'What is the key difference between Stateless and Stateful widgets?',
          options: [
            'StatefulWidget can hold mutable State over time',
            'StatelessWidget cannot take constructor arguments',
            'StatefulWidget only works on Android',
            'StatelessWidget runs on a separate isolate',
          ],
          correctIndex: 0,
        ),
        QuizQuestion(
          prompt: 'Why use async/await with Futures in Dart?',
          options: [
            'To block the UI thread until done',
            'To handle asynchronous operations without freezing the UI',
            'To disable garbage collection',
            'To bypass null safety',
          ],
          correctIndex: 1,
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
        prompt:
            'When analyzing $label, what is the primary goal of optimization?',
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
