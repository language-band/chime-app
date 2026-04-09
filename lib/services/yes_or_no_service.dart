import 'dart:io';
import 'dart:convert';
import 'dart:math';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/chime_app_support.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/llm_config_service.dart';
import 'package:http/http.dart' as http;

class YesOrNoService {
  YesOrNoService({
    required LlmConfigService llmConfigService,
    http.Client? client,
  })  : _llmConfigService = llmConfigService,
        _client = client ?? http.Client(),
        _random = Random();

  final LlmConfigService _llmConfigService;
  final http.Client _client;
  final Random _random;
  final Map<String, List<YesOrNoQuestion>> _cacheByWord =
      <String, List<YesOrNoQuestion>>{};

  bool _didLoadCache = false;

  Future<YesOrNoQuestion?> prepareQuestion({
    required ChimeEntry entry,
    required ChimeSettings settings,
  }) async {
    if (!settings.enableYesOrNo) {
      return null;
    }

    final wordKey = _wordKeyFor(entry.word);
    if (wordKey.isEmpty) {
      return null;
    }

    await _ensureLoaded();
    final localQuestions = List<YesOrNoQuestion>.from(
      _cacheByWord[wordKey] ?? const <YesOrNoQuestion>[],
    );
    final generationProbability = _generationProbability(localQuestions.length);

    if (localQuestions.isNotEmpty &&
        _random.nextDouble() >= generationProbability) {
      return _pickOne(localQuestions);
    }

    if (!_llmConfigService.isConfigured) {
      return localQuestions.isEmpty ? null : _pickOne(localQuestions);
    }

    final generated = await _generateAndStoreBatch(entry);
    if (generated.isNotEmpty) {
      return _pickOne(generated);
    }

    return localQuestions.isEmpty ? null : _pickOne(localQuestions);
  }

  double _generationProbability(int wordCacheCount) {
    const baseProbability = 0.82;
    return ((baseProbability / (1 + wordCacheCount / 3)).clamp(0.06, 0.82))
        .toDouble();
  }

  Future<void> _ensureLoaded() async {
    if (_didLoadCache) {
      return;
    }
    _didLoadCache = true;

    try {
      final file = await _cacheFile();
      if (!await file.exists()) {
        return;
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      for (final entry in decoded.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value;
        if (key.isEmpty || value is! List) {
          continue;
        }
        final items = value
            .whereType<Map>()
            .map(
              (item) => item.map(
                (childKey, childValue) =>
                    MapEntry(childKey.toString(), childValue),
              ),
            )
            .map(YesOrNoQuestion.fromJson)
            .where((item) => item.id.isNotEmpty && item.sentence.isNotEmpty)
            .toList(growable: false);
        if (items.isNotEmpty) {
          _cacheByWord[key] = items;
        }
      }
    } catch (error, stackTrace) {
      ChimeSessionLogger.log(
        '[yes-or-no] Failed to load cache',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<List<YesOrNoQuestion>> _generateAndStoreBatch(ChimeEntry entry) async {
    try {
      final config = _llmConfigService.toData();
      final body = <String, dynamic>{
        'model': config.model,
        'messages': <Map<String, String>>[
          <String, String>{
            'role': 'system',
            'content': 'You create yes-or-no vocabulary usage questions. '
                'Return strict JSON only. Generate both correct and incorrect '
                'sentences for the target word in context.',
          },
          <String, String>{
            'role': 'user',
            'content': _buildPrompt(entry),
          },
        ],
      };

      final response = await _client
          .post(
            Uri.parse('${config.baseUrl}/chat/completions'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${config.apiKey}',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        ChimeSessionLogger.log(
          '[yes-or-no] Generation failed with status ${response.statusCode}',
        );
        return const <YesOrNoQuestion>[];
      }

      final decoded = jsonDecode(response.body);
      final messageContent = _extractMessageContent(decoded);
      if (messageContent == null || messageContent.trim().isEmpty) {
        return const <YesOrNoQuestion>[];
      }

      final payload = _extractJsonObject(messageContent);
      if (payload == null) {
        return const <YesOrNoQuestion>[];
      }

      final questions = _parseQuestions(entry, payload);
      if (questions.isEmpty) {
        return const <YesOrNoQuestion>[];
      }

      final wordKey = _wordKeyFor(entry.word);
      final merged = <YesOrNoQuestion>[
        ...?_cacheByWord[wordKey],
        ...questions,
      ];
      _cacheByWord[wordKey] = _dedupeQuestions(merged);
      await _persist();
      return questions;
    } catch (error, stackTrace) {
      ChimeSessionLogger.log(
        '[yes-or-no] Generation threw',
        error: error,
        stackTrace: stackTrace,
      );
      return const <YesOrNoQuestion>[];
    }
  }

  String _buildPrompt(ChimeEntry entry) {
    return '''
Return JSON with this shape only:
{
  "word": "${entry.word}",
  "correct": [{"sentence": "...", "explanation": "..."}],
  "incorrect": [{"sentence": "...", "explanation": "..."}]
}

Rules:
- The question is only about whether the target word is used correctly and naturally in the sentence.
- Generate 3 correct sentences and 3 incorrect sentences.
- The incorrect ones must still look plausible, but the target word usage must be wrong or unsuitable in context.
- Keep sentences concise and natural.
- Explanation must be short.
- Do not add markdown fences.

Word: ${entry.word}
Phonetic: ${entry.phonetic}
Translation: ${entry.translation}
Reference example: ${entry.example}
''';
  }

  String? _extractMessageContent(Object? decoded) {
    if (decoded is! Map) {
      return null;
    }
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      return null;
    }
    final first = choices.first;
    if (first is! Map) {
      return null;
    }
    final message = first['message'];
    if (message is! Map) {
      return null;
    }
    final content = message['content'];
    if (content is String) {
      return content;
    }
    if (content is List) {
      for (final item in content.whereType<Map>()) {
        final text = item['text'];
        if (text is String && text.trim().isNotEmpty) {
          return text;
        }
      }
    }
    return null;
  }

  Map<String, dynamic>? _extractJsonObject(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          final decoded = jsonDecode(raw.substring(start, end + 1));
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
          if (decoded is Map) {
            return decoded.map((key, value) => MapEntry(key.toString(), value));
          }
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }

  List<YesOrNoQuestion> _parseQuestions(
    ChimeEntry entry,
    Map<String, dynamic> payload,
  ) {
    final wordKey = _wordKeyFor(entry.word);
    final createdAt = DateTime.now().toIso8601String();
    return <YesOrNoQuestion>[
      ..._mapQuestionGroup(
        word: entry.word,
        wordKey: wordKey,
        createdAt: createdAt,
        items: payload['correct'],
        isCorrect: true,
      ),
      ..._mapQuestionGroup(
        word: entry.word,
        wordKey: wordKey,
        createdAt: createdAt,
        items: payload['incorrect'],
        isCorrect: false,
      ),
    ];
  }

  List<YesOrNoQuestion> _mapQuestionGroup({
    required String word,
    required String wordKey,
    required String createdAt,
    required Object? items,
    required bool isCorrect,
  }) {
    final normalizedItems = _normalizeQuestionItems(items);
    return normalizedItems
        .map((item) {
          final sentence = (item['sentence'] ?? '').toString().trim();
          final explanation = (item['explanation'] ?? '').toString().trim();
          if (sentence.isEmpty) {
            return null;
          }
          return YesOrNoQuestion(
            id: '$wordKey:${sentence.hashCode}:${isCorrect ? '1' : '0'}',
            wordKey: wordKey,
            word: word,
            sentence: sentence,
            isCorrect: isCorrect,
            explanation: explanation,
            createdAt: createdAt,
          );
        })
        .whereType<YesOrNoQuestion>()
        .toList(growable: false);
  }

  List<Map<String, dynamic>> _normalizeQuestionItems(Object? items) {
    if (items is List) {
      return items
          .whereType<Map>()
          .map(
            (item) => item.map((key, value) => MapEntry(key.toString(), value)),
          )
          .toList(growable: false);
    }
    if (items is Map) {
      return <Map<String, dynamic>>[
        items.map((key, value) => MapEntry(key.toString(), value)),
      ];
    }
    if (items is String && items.trim().isNotEmpty) {
      return <Map<String, dynamic>>[
        <String, dynamic>{
          'sentence': items.trim(),
          'explanation': '',
        },
      ];
    }
    return const <Map<String, dynamic>>[];
  }

  List<YesOrNoQuestion> _dedupeQuestions(List<YesOrNoQuestion> items) {
    final byId = <String, YesOrNoQuestion>{};
    for (final item in items) {
      byId[item.id] = item;
    }
    return byId.values.toList(growable: false);
  }

  YesOrNoQuestion? _pickOne(List<YesOrNoQuestion> items) {
    if (items.isEmpty) {
      return null;
    }
    return items[_random.nextInt(items.length)];
  }

  Future<void> _persist() async {
    final file = await _cacheFile();
    final payload = <String, dynamic>{};
    for (final entry in _cacheByWord.entries) {
      payload[entry.key] = entry.value.map((item) => item.toJson()).toList();
    }
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
  }

  Future<File> _cacheFile() async {
    final root = await getChimeApplicationSupportDirectory();
    final dir = Directory(
      '${root.path}${Platform.pathSeparator}yes_or_no',
    );
    await dir.create(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}cache.json');
  }

  String _wordKeyFor(String word) {
    return word.trim().toLowerCase();
  }
}
