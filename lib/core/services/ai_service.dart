import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../providers/priorities_provider.dart';

class AIService {
  AIService._();
  static final AIService instance = AIService._();

  static const _baseUrl = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-haiku-4-5-20251001';
  static const _apiVersion = '2023-06-01';
  static const _secureKeyName = 'anthropic_api_key';

  final _secureStorage = const FlutterSecureStorage();

  Future<String?> _getApiKey() async {
    final stored = await _secureStorage.read(key: _secureKeyName);
    if (stored != null && stored.isNotEmpty && stored != 'your_key_here') {
      return stored;
    }
    final fromEnv = dotenv.env['ANTHROPIC_API_KEY'];
    if (fromEnv != null && fromEnv.isNotEmpty && fromEnv != 'your_key_here') {
      await _secureStorage.write(key: _secureKeyName, value: fromEnv);
      return fromEnv;
    }
    return null;
  }

  Future<bool> isConnected() async {
    try {
      final resp = await http.head(
        Uri.parse('https://api.anthropic.com'),
        headers: {'x-api-key': 'ping'},
      ).timeout(const Duration(seconds: 5));
      return resp.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _post(String systemPrompt, String userPrompt, int maxTokens) async {
    final apiKey = await _getApiKey();
    if (apiKey == null) {
      if (kDebugMode) debugPrint('[AIService] No API key configured.');
      return null;
    }

    final body = jsonEncode({
      'model': _model,
      'max_tokens': maxTokens,
      'system': systemPrompt,
      'messages': [
        {'role': 'user', 'content': userPrompt},
      ],
    });

    try {
      final resp = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'x-api-key': apiKey,
          'anthropic-version': _apiVersion,
          'content-type': 'application/json',
        },
        body: body,
      ).timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final content = decoded['content'] as List<dynamic>;
        return (content.first as Map<String, dynamic>)['text'] as String?;
      } else {
        if (kDebugMode) {
          debugPrint('[AIService] HTTP ${resp.statusCode}: ${resp.body.substring(0, resp.body.length.clamp(0, 200))}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[AIService] Request error: $e');
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // 1. generateDailyPriorities
  // --------------------------------------------------------------------------
  static const _prioritySystem =
      'You are Chief, an AI executive planner for ambitious entrepreneurs and professionals. '
      'You generate focused, actionable daily priorities based on the user\'s goals. '
      'Always respond with valid JSON only. No preamble, no explanation, no markdown.';

  Future<List<Priority>> generateDailyPriorities({
    required List<String> goals,
    required String focusTime,
    required List<String> completedYesterday,
  }) async {
    final userPrompt = '''Generate exactly 5 daily priorities for today based on these goals: ${goals.where((g) => g.isNotEmpty).join(', ')}
The user does deep work during: $focusTime
Tasks completed yesterday: ${completedYesterday.isEmpty ? 'none' : completedYesterday.join(', ')}

Return a JSON array of exactly 5 objects with this structure:
[
  {
    "id": "unique string",
    "title": "specific actionable task",
    "tag": "Revenue" | "Health" | "Delivery" | "Learning" | "Admin",
    "minutes": number between 15 and 90,
    "reasoning": "one sentence why this matters today"
  }
]

Rules:
- Tasks must be specific and actionable, not vague
- At least one task must directly move the revenue goal forward
- Vary time estimates realistically
- Never repeat tasks from yesterday
- Order by impact, highest first''';

    final raw = await _post(_prioritySystem, userPrompt, 1000);
    if (raw == null) return [];

    try {
      final jsonStr = _extractJson(raw);
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.asMap().entries.map((e) {
        return _mapToPriority(e.value as Map<String, dynamic>, e.key);
      }).toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[AIService] Parse error: $e\nRaw: $raw');
      return [];
    }
  }

  // --------------------------------------------------------------------------
  // 2. generateWeeklyInsight — enriched with real streak + category data
  // --------------------------------------------------------------------------
  Future<String> generateWeeklyInsight({
    required List<Priority> completedThisWeek,
    required Map<String, double> categoryCompletion,
    int currentStreak = 0,
    int bestStreak = 0,
    int totalDone = 0,
    int completedToday = 0,
  }) async {
    final catStr = categoryCompletion.entries
        .map((e) => '${e.key}: ${(e.value * 100).round()}%')
        .join(', ');

    final userPrompt = '''Analyze this entrepreneur's week and give a sharp 2-3 sentence insight.
Be specific, honest, and motivating. Max 60 words. Plain text only.

Data:
- Tasks completed this week: $totalDone
- Current streak: $currentStreak days
- Best streak: $bestStreak days
- Category completion: ${catStr.isEmpty ? 'no data yet' : catStr}
- Today's completions: $completedToday of ${completedThisWeek.length + (5 - completedToday).clamp(0, 5)}

Tone: like a sharp business coach. No fluff. Acknowledge what's working and call out the biggest gap directly.''';

    final result = await _post(_prioritySystem, userPrompt, 200);
    return result ?? '';
  }

  // --------------------------------------------------------------------------
  // 3. generateDecisionAdvice
  // --------------------------------------------------------------------------
  Future<String> generateDecisionAdvice(String decisionTitle) async {
    final userPrompt =
        'You are Chief. The user is considering: $decisionTitle\n'
        'Give 2-3 bullet points of sharp, honest advice an experienced entrepreneur '
        'would give. Be direct. No fluff. Max 40 words total.\n'
        'Return plain text only. Use • as bullet character.';

    final result = await _post(_prioritySystem, userPrompt, 150);
    return result ?? '';
  }

  // --------------------------------------------------------------------------
  // 4. generateDecisionInsight — pattern analysis across logged decisions
  // --------------------------------------------------------------------------
  Future<String> generateDecisionInsight(Map<String, dynamic> data) async {
    final goodTitles = (data['goodDecisionTitles'] as List<dynamic>).join(', ');
    final regretTitles = (data['regretDecisionTitles'] as List<dynamic>).join(', ');

    final userPrompt = 'Analyze this entrepreneur\'s decision history and give a sharp 2-3 sentence pattern insight.\n'
        'Be specific and direct like a trusted advisor. Max 50 words. Plain text only. No bullet points.\n\n'
        'Data:\n'
        '- Total decisions logged: ${data['totalDecisions']}\n'
        '- Good decisions: ${data['goodCount']}\n'
        '- Regrets: ${data['regretCount']}\n'
        '- Pending: ${data['pendingCount']}\n'
        '- Most active category: ${data['topCategory']}\n'
        '- Recent good decisions: ${goodTitles.isEmpty ? 'none' : goodTitles}\n'
        '- Recent regrets: ${regretTitles.isEmpty ? 'none' : regretTitles}\n\n'
        'Focus on: what pattern separates their good vs regret decisions.\n'
        'If less than 3 decisions logged, encourage them to log more for meaningful patterns.';

    final result = await _post(_prioritySystem, userPrompt, 150);
    return result ?? '';
  }

  // --------------------------------------------------------------------------
  // Helpers
  // --------------------------------------------------------------------------
  String _extractJson(String raw) {
    final start = raw.indexOf('[');
    final end = raw.lastIndexOf(']');
    if (start != -1 && end != -1) return raw.substring(start, end + 1);
    return raw.trim();
  }

  TagCategory _tagFromString(String tag) {
    switch (tag.toLowerCase()) {
      case 'revenue': return TagCategory.revenue;
      case 'health': return TagCategory.health;
      case 'learning': return TagCategory.learning;
      case 'admin': return TagCategory.admin;
      default: return TagCategory.delivery;
    }
  }

  Priority _mapToPriority(Map<String, dynamic> item, int index) {
    return Priority(
      id: (item['id'] as String?) ?? 'ai_$index',
      title: (item['title'] as String?) ?? 'Unnamed task',
      category: _tagFromString((item['tag'] as String?) ?? 'Delivery'),
      minutes: (item['minutes'] as num?)?.toInt() ?? 30,
    );
  }
}
