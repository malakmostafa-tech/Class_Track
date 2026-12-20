import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:class_track/features/teacher/data/ai_quiz_generator_service.dart';

String _sampleQuestionsJson({String prefix = 'Question'}) {
  return jsonEncode({
    'questions': List.generate(
      5,
      (i) => {
        'prompt': '$prefix ${i + 1}?',
        'options': ['Option A$i', 'Option B$i', 'Option C$i', 'Option D$i'],
        'correctIndex': i % 4,
      },
    ),
  });
}

void main() {
  group('AiQuizGeneratorService', () {
    test('uses Groq as primary provider when GROQ_API_KEY is configured', () async {
      Uri? capturedUri;
      Map<String, String>? capturedHeaders;
      Map<String, dynamic>? capturedBody;

      final service = AiQuizGeneratorService(
        groqApiKey: 'gsk_test_123',
        geminiApiKey: 'gem_test_456',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          capturedUri = uri;
          capturedHeaders = headers;
          capturedBody = jsonDecode(body) as Map<String, dynamic>;
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'choices': [
                {
                  'message': {'content': _sampleQuestionsJson(prefix: 'Groq Q')},
                },
              ],
            }),
          );
        },
      );

      final result = await service.generateQuiz(
        courseCode: 'CS201',
        courseName: 'Data Structures',
        topic: 'Stacks',
      );

      expect(result.source, AiQuizSource.groq);
      expect(result.isLiveAi, isTrue);
      expect(result.model, 'openai/gpt-oss-20b');
      expect(result.questions, hasLength(5));
      expect(result.questions.first.prompt, 'Groq Q 1?');
      expect(result.fallbackReason, isNull);
      expect(capturedUri.toString(), 'https://api.groq.com/openai/v1/chat/completions');
      expect(capturedHeaders?['Authorization'], 'Bearer gsk_test_123');
      expect(capturedBody?['response_format'], {'type': 'json_object'});
    });

    test('uses Gemini with thinkingBudget 0, schema, header key, and strips markdown fences', () async {
      Uri? capturedUri;
      Map<String, String>? capturedHeaders;
      Map<String, dynamic>? capturedBody;

      final rawFenced = '```json\n${jsonEncode(List.generate(
        5,
        (i) => {
          'prompt': 'Gemini Q ${i + 1}?',
          'options': ['A$i', 'B$i', 'C$i', 'D$i'],
          'correctIndex': 1,
        },
      ))}\n```';

      final service = AiQuizGeneratorService(
        groqApiKey: '',
        geminiApiKey: 'gem_secret_key',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          capturedUri = uri;
          capturedHeaders = headers;
          capturedBody = jsonDecode(body) as Map<String, dynamic>;
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': rawFenced},
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      final result = await service.generateQuiz(
        courseCode: 'CS202',
        courseName: 'Database Systems',
        topic: 'Joins',
      );

      expect(result.source, AiQuizSource.gemini);
      expect(result.isLiveAi, isTrue);
      expect(result.model, 'gemini-2.5-flash');
      expect(result.questions, hasLength(5));
      expect(result.questions.first.prompt, 'Gemini Q 1?');
      expect(capturedUri.toString(), isNot(contains('gem_secret_key')));
      expect(capturedHeaders?['x-goog-api-key'], 'gem_secret_key');
      final genConfig = capturedBody?['generationConfig'] as Map<String, dynamic>;
      expect(genConfig['thinkingConfig'], {'thinkingBudget': 0});
      expect(genConfig['responseSchema'], isA<Map<String, dynamic>>());
    });

    test('fails over automatically from Groq 429 to Gemini', () async {
      final calledHosts = <String>[];

      final service = AiQuizGeneratorService(
        groqApiKey: 'gsk_test_123',
        geminiApiKey: 'gem_test_456',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          calledHosts.add(uri.host);
          if (uri.host == 'api.groq.com') {
            return const AiHttpResponse(statusCode: 429, body: 'rate limited');
          }
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': _sampleQuestionsJson(prefix: 'Fallback Gemini')},
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      final result = await service.generateQuiz(
        courseCode: 'CS201',
        courseName: 'Data Structures',
      );

      expect(result.source, AiQuizSource.gemini);
      expect(result.questions.first.prompt, 'Fallback Gemini 1?');
      expect(calledHosts, ['api.groq.com', 'api.groq.com', 'generativelanguage.googleapis.com']);
    });

    test('retries Gemini with gemini-2.5-flash-lite after HTTP 503', () async {
      final calledPaths = <String>[];

      final service = AiQuizGeneratorService(
        groqApiKey: '',
        geminiApiKey: 'gem_test_456',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          calledPaths.add(uri.path);
          if (uri.path.contains('gemini-2.5-flash:')) {
            return const AiHttpResponse(statusCode: 503, body: 'overloaded');
          }
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': _sampleQuestionsJson(prefix: 'Lite Q')},
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      final result = await service.generateQuiz(
        courseCode: 'CS201',
        courseName: 'Data Structures',
      );

      expect(result.source, AiQuizSource.gemini);
      expect(result.model, 'gemini-2.5-flash-lite');
      expect(calledPaths.length, 2);
      expect(calledPaths[0], contains('gemini-2.5-flash:generateContent'));
      expect(calledPaths[1], contains('gemini-2.5-flash-lite:generateContent'));
    });

    test('falls back locally with clear reason when no keys or invalid JSON', () async {
      final noKeyService = const AiQuizGeneratorService(
        groqApiKey: '',
        geminiApiKey: '',
        fallbackDelay: Duration.zero,
      );
      final noKeyResult = await noKeyService.generateQuiz(
        courseCode: 'CS202',
        courseName: 'Database Systems',
      );
      expect(noKeyResult.source, AiQuizSource.localFallback);
      expect(noKeyResult.isLiveAi, isFalse);
      expect(noKeyResult.questions, hasLength(5));
      expect(noKeyResult.fallbackReason, contains('No API key configured'));
      expect(noKeyResult.questions.first.prompt, contains('SQL'));

      final badJsonService = AiQuizGeneratorService(
        groqApiKey: 'gsk_bad',
        geminiApiKey: '',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'choices': [
                {
                  'message': {'content': '{"questions":[{"prompt":"Only one","options":["A","B"],"correctIndex":0}]}'},
                },
              ],
            }),
          );
        },
      );
      final badResult = await badJsonService.generateQuiz(
        courseCode: 'NET101',
        courseName: 'Computer Networks',
      );
      expect(badResult.source, AiQuizSource.localFallback);
      expect(badResult.questions, hasLength(5));
      expect(badResult.fallbackReason, contains('Expected 5 valid quiz questions'));
    });

    test('handles Arabic topics cleanly with remote mock and fallback', () async {
      String? sentBody;
      final service = AiQuizGeneratorService(
        groqApiKey: 'gsk_ar',
        geminiApiKey: '',
        fallbackDelay: Duration.zero,
        httpPost: (uri, {required headers, required body, required timeout}) async {
          sentBody = body;
          return AiHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'choices': [
                {
                  'message': {'content': _sampleQuestionsJson(prefix: 'سؤال')},
                },
              ],
            }),
          );
        },
      );

      final result = await service.generateQuiz(
        courseCode: 'CS201',
        courseName: 'هياكل البيانات',
        topic: 'المكدسات والطوابير',
      );

      expect(sentBody, contains('المكدسات والطوابير'));
      expect(result.source, AiQuizSource.groq);
      expect(result.questions.first.prompt, 'سؤال 1?');

      final offline = const AiQuizGeneratorService(
        groqApiKey: '',
        geminiApiKey: '',
        fallbackDelay: Duration.zero,
      );
      final offlineResult = await offline.generateQuiz(
        courseCode: 'AR101',
        courseName: 'مقدمة في البرمجة',
        topic: 'المتغيرات والحلقات',
      );
      expect(offlineResult.questions, hasLength(5));
      expect(offlineResult.questions.first.prompt, contains('المتغيرات والحلقات'));
    });
  });
}
