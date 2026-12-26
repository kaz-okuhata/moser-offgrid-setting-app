import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/watch_models.dart';

class AiModelOption {
  const AiModelOption(this.id, this.label);
  final String id;
  final String label;
}

enum AiProvider {
  none('none', 'On-Device', '', []),
  openai('openai', 'OpenAI (ChatGPT)', 'gpt-6-luna', [
    AiModelOption('gpt-6.3-astra', 'GPT-6.3 Astra — Flagship'),
    AiModelOption('gpt-6.2-sol', 'GPT-6.2 Sol — Balanced'),
    AiModelOption('gpt-6.1-terra', 'GPT-6.1 Terra — Fast'),
    AiModelOption('gpt-6-luna', 'GPT-6 Luna — Ultra-Fast'),
  ]),
  gemini('gemini', 'Google Gemini', 'gemini-3.8-flash', [
    AiModelOption('gemini-4-carbon', 'Gemini 4 Carbon — Flagship'),
    AiModelOption('gemini-4-neon', 'Gemini 4 Neon — High Speed'),
    AiModelOption('gemini-3.8-flash', 'Gemini 3.8 Flash — Balanced'),
    AiModelOption('gemini-3.5-flash-lite', 'Gemini 3.5 Flash-Lite — Ultra-Fast'),
  ]),
  claude('claude', 'Anthropic Claude', 'claude-sonnet-5-6', [
    AiModelOption('claude-opus-5-6', 'Claude Opus 5.6 — Flagship'),
    AiModelOption('claude-sonnet-5-6', 'Claude Sonnet 5.6 — Balanced'),
    AiModelOption('claude-haiku-5-5', 'Claude Haiku 5.5 — Ultra-Fast'),
  ]),
  custom('custom', 'Custom (OpenAI-Compatible)', 'gpt-6-luna', []);

  const AiProvider(this.id, this.label, this.defaultModel, this.modelOptions);
  final String id;
  final String label;
  final String defaultModel;
  final List<AiModelOption> modelOptions;

  List<String> get presetModels => modelOptions.map((m) => m.id).toList();

  static AiProvider fromId(String? id) {
    return AiProvider.values.firstWhere((p) => p.id == id, orElse: () => AiProvider.none);
  }
}

class AiConfig {
  const AiConfig({
    this.provider = AiProvider.none,
    this.apiKey = '',
    this.model = '',
    this.customBaseUrl = '',
  });

  final AiProvider provider;
  final String apiKey;
  final String model;
  final String customBaseUrl;

  String get effectiveModel => model.trim().isNotEmpty ? model.trim() : provider.defaultModel;

  bool get isConfigured {
    if (provider == AiProvider.none) return false;
    if (apiKey.trim().isEmpty) return false;
    if (provider == AiProvider.custom && !isSafeCustomBaseUrl(customBaseUrl)) return false;
    return effectiveModel.isNotEmpty;
  }

  /// Require HTTPS for custom endpoints (allow plain HTTP only for localhost / 127.0.0.1 dev servers).
  static bool isSafeCustomBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    if (uri.scheme == 'https') return true;
    if (uri.scheme == 'http' && (uri.host == 'localhost' || uri.host == '127.0.0.1')) return true;
    return false;
  }

  AiConfig copyWith({
    AiProvider? provider,
    String? apiKey,
    String? model,
    String? customBaseUrl,
  }) {
    return AiConfig(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      customBaseUrl: customBaseUrl ?? this.customBaseUrl,
    );
  }
}

class AiAction {
  const AiAction({
    required this.action,
    this.slot = 2,
    this.minutes,
    this.hour,
    this.minute,
    this.repeatMask,
    this.enabled,
    this.cityIndex,
    this.timeFormat24h,
    this.dstEnabled,
  });

  final String action;
  final int slot;
  final int? minutes;
  final int? hour;
  final int? minute;
  final int? repeatMask;
  final bool? enabled;
  final int? cityIndex;
  final bool? timeFormat24h;
  final bool? dstEnabled;

  static AiAction fromJson(Map<String, dynamic> j) {
    return AiAction(
      action: (j['action'] ?? '').toString(),
      slot: (j['slot'] is num) ? (j['slot'] as num).toInt() : 2,
      minutes: (j['minutes'] is num) ? (j['minutes'] as num).toInt() : null,
      hour: (j['hour'] is num) ? (j['hour'] as num).toInt() : null,
      minute: (j['minute'] is num) ? (j['minute'] as num).toInt() : null,
      repeatMask: (j['repeat_mask'] is num) ? (j['repeat_mask'] as num).toInt() : null,
      enabled: j['enabled'] is bool ? j['enabled'] as bool : null,
      cityIndex: (j['city_index'] is num) ? (j['city_index'] as num).toInt() : null,
      timeFormat24h: j['time_format_24h'] is bool ? j['time_format_24h'] as bool : null,
      dstEnabled: j['dst_enabled'] is bool ? j['dst_enabled'] as bool : null,
    );
  }
}

class AiParseResult {
  const AiParseResult({required this.summary, required this.actions});

  final String summary;
  final List<AiAction> actions;
}

/// Direct device-to-provider BYOK natural language parser (OpenAI / Gemini / Claude / Custom).
class AiWatchParserService {
  AiWatchParserService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final String _cityListPrompt =
      kGmtCities.map((c) => '${c.index}:${c.name}').join(', ');

  static final String systemPrompt = '''
You are a command parser for an H. Moser & Cie. Off-Grid hybrid watch.
Convert the user's natural language request (Japanese, English, French, German, Italian, or Spanish) into a JSON object with:
{
  "summary": "short confirmation in the user's requested language (lang)",
  "actions": [ ...one or more action objects... ]
}

Allowed action objects:
1. {"action": "alarm_in", "slot": 1 or 2 (default 2), "minutes": integer 1..1440}
   - Use ONLY for relative durations (e.g. "in 15 minutes", "10分後", "1 hour from now"). Never convert an explicit clock time into alarm_in.
2. {"action": "alarm_set", "slot": 1 or 2 (default 2), "hour": 0..23, "minute": 0..59, "repeat_mask": integer 0..127 (default 127), "enabled": true}
   - ALWAYS use alarm_set for explicit clock times (e.g. "20:35", "7:30 AM", "20時35分にワンタイム").
   - repeat_mask bits: 0=Once (one-time / non-repeating / 1回だけ / ワンタイム), Sun=1, Mon=2, Tue=4, Wed=8, Thu=16, Fri=32, Sat=64. Everyday=127, Weekdays=62, Weekends=65.
3. {"action": "alarm_disable", "slot": 1 or 2 (default 2)}
4. {"action": "set_home_city", "city_index": integer 0..36}
   - Cities: $_cityListPrompt
5. {"action": "set_pref", "time_format_24h": boolean (optional), "dst_enabled": boolean (optional)}
6. {"action": "sync_time"}

If the request cannot be mapped to any watch action, return {"summary": "reason in lang", "actions": []}.
Always return valid JSON only, with no markdown code fences.
''';

  Future<AiParseResult> parse({
    required AiConfig config,
    required String text,
    required String lang,
    required String activeCity,
    required DateTime nowUtc,
    DateTime? activeCityLocalTime,
  }) async {
    final localStr = activeCityLocalTime != null
        ? '${activeCityLocalTime.year.toString().padLeft(4, '0')}-'
            '${activeCityLocalTime.month.toString().padLeft(2, '0')}-'
            '${activeCityLocalTime.day.toString().padLeft(2, '0')} '
            '${activeCityLocalTime.hour.toString().padLeft(2, '0')}:'
            '${activeCityLocalTime.minute.toString().padLeft(2, '0')}'
        : null;
    final userPrompt = [
      'Preferred reply language (ISO 639-1): $lang',
      'Current watch UTC time: ${nowUtc.toIso8601String()}',
      'Active watch city: $activeCity',
      if (localStr != null) 'Current local time in $activeCity: $localStr',
      'User request: $text',
    ].join('\n');

    final rawContent = switch (config.provider) {
      AiProvider.openai => await _callOpenAiCompatible(
          url: 'https://api.openai.com/v1/chat/completions',
          apiKey: config.apiKey.trim(),
          model: config.effectiveModel,
          userPrompt: userPrompt,
        ),
      AiProvider.custom => await _callOpenAiCompatible(
          url: _normalizeCustomUrl(config.customBaseUrl.trim()),
          apiKey: config.apiKey.trim(),
          model: config.effectiveModel,
          userPrompt: userPrompt,
        ),
      AiProvider.gemini => await _callGemini(
          apiKey: config.apiKey.trim(),
          model: config.effectiveModel,
          userPrompt: userPrompt,
        ),
      AiProvider.claude => await _callClaude(
          apiKey: config.apiKey.trim(),
          model: config.effectiveModel,
          userPrompt: userPrompt,
        ),
      AiProvider.none => throw StateError('AI provider is disabled'),
    };

    return decodeJsonResponse(rawContent);
  }

  static String _normalizeCustomUrl(String base) {
    if (!AiConfig.isSafeCustomBaseUrl(base)) {
      throw StateError('HTTPS is required for custom AI endpoints (plain HTTP is only allowed for localhost).');
    }
    final trimmed = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    if (trimmed.endsWith('/chat/completions')) return trimmed;
    return '$trimmed/chat/completions';
  }

  Future<String> _callOpenAiCompatible({
    required String url,
    required String apiKey,
    required String model,
    required String userPrompt,
  }) async {
    // Omit temperature for compatibility with GPT-6 Luna / reasoning models
    final resp = await _client
        .post(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'response_format': {'type': 'json_object'},
            'messages': [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': userPrompt},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('API ${resp.statusCode}: ${resp.body.substring(0, resp.body.length.clamp(0, 160))}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    final msg = choices?.isNotEmpty == true ? (choices!.first as Map<String, dynamic>)['message'] : null;
    return (msg is Map<String, dynamic> ? msg['content']?.toString() : null) ?? '{}';
  }

  Future<String> _callGemini({
    required String apiKey,
    required String model,
    required String userPrompt,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );
    final resp = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': userPrompt},
                ],
              },
            ],
            'generationConfig': {'responseMimeType': 'application/json'},
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('Gemini ${resp.statusCode}: ${resp.body.substring(0, resp.body.length.clamp(0, 160))}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    final content = candidates?.isNotEmpty == true ? (candidates!.first as Map<String, dynamic>)['content'] : null;
    final parts = content is Map<String, dynamic> ? content['parts'] as List<dynamic>? : null;
    return (parts?.isNotEmpty == true ? (parts!.first as Map<String, dynamic>)['text']?.toString() : null) ?? '{}';
  }

  Future<String> _callClaude({
    required String apiKey,
    required String model,
    required String userPrompt,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'max_tokens': 512,
            'system': systemPrompt,
            'messages': [
              {'role': 'user', 'content': userPrompt},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('Claude ${resp.statusCode}: ${resp.body.substring(0, resp.body.length.clamp(0, 160))}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>?;
    final first = content?.isNotEmpty == true ? content!.first as Map<String, dynamic> : null;
    return first?['text']?.toString() ?? '{}';
  }

  /// Safely strips markdown code fences and parses JSON into [AiParseResult].
  static AiParseResult decodeJsonResponse(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start >= 0 && end > start) {
      cleaned = cleaned.substring(start, end + 1);
    }
    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected JSON object');
    }
    final summary = decoded['summary']?.toString() ?? '';
    final rawActions = decoded['actions'];
    if (rawActions is! List) {
      return AiParseResult(summary: summary, actions: const []);
    }
    final actions = rawActions
        .whereType<Map>()
        .map((m) => AiAction.fromJson(Map<String, dynamic>.from(m)))
        .where((a) => a.action.isNotEmpty)
        .toList();
    return AiParseResult(summary: summary, actions: actions);
  }
}
