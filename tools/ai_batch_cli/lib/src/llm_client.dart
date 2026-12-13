import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ai_question_validation/ai_question_validation.dart';

const Map<String, dynamic> pass1QuestionJsonSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['stemMd', 'options', 'answer', 'explanationMd', 'anchorQuote'],
  'properties': {
    'stemMd': {'type': 'string'},
    'options': {
      'type': 'array',
      'minItems': 4,
      'maxItems': 4,
      'items': {
        'type': 'object',
        'additionalProperties': false,
        'required': ['key', 'textMd'],
        'properties': {
          'key': {
            'type': 'string',
            'enum': ['A', 'B', 'C', 'D'],
          },
          'textMd': {'type': 'string'},
        },
      },
    },
    'answer': {
      'type': 'string',
      'enum': ['A', 'B', 'C', 'D'],
    },
    'explanationMd': {'type': 'string'},
    'anchorQuote': {'type': 'string'},
  },
};

final class LlmGeneratedQuestion {
  const LlmGeneratedQuestion({
    required this.succeeded,
    this.stemMd,
    this.options = const [],
    this.answer,
    this.explanationMd,
    this.anchorQuote,
    this.resolvedModelVersion,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.durationMs = 0,
    this.errorSummary,
  });

  final bool succeeded;
  final String? stemMd;
  final List<ValidationOptionInput> options;
  final String? answer;
  final String? explanationMd;
  final String? anchorQuote;
  final String? resolvedModelVersion;
  final int inputTokens;
  final int outputTokens;
  final int durationMs;
  final String? errorSummary;
}

final class LlmBlindSolveResponse {
  const LlmBlindSolveResponse({
    required this.succeeded,
    this.rawAnswer,
    this.rationale,
    this.resolvedModelVersion,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.durationMs = 0,
    this.errorSummary,
  });

  final bool succeeded;
  final String? rawAnswer;
  final String? rationale;
  final String? resolvedModelVersion;
  final int inputTokens;
  final int outputTokens;
  final int durationMs;
  final String? errorSummary;
}

final class _HttpResponseData {
  const _HttpResponseData({
    required this.statusCode,
    required this.body,
    this.retryAfterHeader,
  });

  final int statusCode;
  final String body;
  final String? retryAfterHeader;
}

final class LlmClient {
  LlmClient({
    HttpClient? httpClient,
    Future<void> Function(Duration)? sleep,
    this.requestTimeout = const Duration(seconds: 90),
    this.connectionTimeout = const Duration(seconds: 20),
  })  : _httpClient = httpClient ?? HttpClient(),
        _sleep = sleep ?? Future<void>.delayed {
    _httpClient.connectionTimeout = connectionTimeout;
  }

  final HttpClient _httpClient;
  final Future<void> Function(Duration) _sleep;
  final Duration requestTimeout;
  final Duration connectionTimeout;

  void close({bool force = false}) {
    _httpClient.close(force: force);
  }

  static String? resolveApiKey(
    String protocol, {
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final generic = env['AI_BATCH_API_KEY']?.trim();
    if (generic != null && generic.isNotEmpty) return generic;
    if (protocol == 'anthropic') {
      final key = env['ANTHROPIC_API_KEY']?.trim();
      if (key != null && key.isNotEmpty) return key;
    } else {
      final key = env['OPENAI_API_KEY']?.trim();
      if (key != null && key.isNotEmpty) return key;
    }
    return null;
  }

  static String resolveBaseUrl(
    String protocol, {
    String? overrideUrl,
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final raw = (overrideUrl ?? env['AI_BATCH_BASE_URL'] ?? '').trim();
    if (raw.isNotEmpty) return raw;
    return protocol == 'anthropic'
        ? 'https://api.anthropic.com'
        : 'https://api.openai.com/v1';
  }

  static double computeCostUsd({
    required int inputTokens,
    required int outputTokens,
    required double inputPricePer1M,
    required double outputPricePer1M,
  }) {
    return (inputTokens / 1000000.0) * inputPricePer1M +
        (outputTokens / 1000000.0) * outputPricePer1M;
  }

  Future<LlmGeneratedQuestion> generateQuestion({
    required String protocol,
    required String baseUrl,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0.7,
    int maxTokens = 16384,
  }) async {
    final stopwatch = Stopwatch()..start();
    final result = await _executeWithRetry(
      protocol: protocol,
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      schemaName: 'generate_single_choice',
      jsonSchema: pass1QuestionJsonSchema,
      anthropicJsonHint:
          '請僅輸出單一合法 JSON 物件：{"stemMd":"...","options":[{"key":"A","textMd":"..."},{"key":"B","textMd":"..."},{"key":"C","textMd":"..."},{"key":"D","textMd":"..."}],"answer":"A|B|C|D","explanationMd":"...","anchorQuote":"..."}',
    );

    if (!result.succeeded || result.decodedPayload == null) {
      return LlmGeneratedQuestion(
        succeeded: false,
        resolvedModelVersion: result.resolvedModelVersion,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        durationMs: stopwatch.elapsedMilliseconds,
        errorSummary: result.errorSummary ?? 'Pass 1 回傳無效 JSON',
      );
    }

    final parsed = _extractQuestionPayload(result.decodedPayload!);
    if (parsed == null) {
      return LlmGeneratedQuestion(
        succeeded: false,
        resolvedModelVersion: result.resolvedModelVersion,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        durationMs: stopwatch.elapsedMilliseconds,
        errorSummary: 'Pass 1 JSON 缺少 stemMd/options/answer',
      );
    }

    return LlmGeneratedQuestion(
      succeeded: true,
      stemMd: parsed.stemMd,
      options: parsed.options,
      answer: parsed.answer,
      explanationMd: parsed.explanationMd,
      anchorQuote: parsed.anchorQuote,
      resolvedModelVersion: result.resolvedModelVersion,
      inputTokens: result.inputTokens,
      outputTokens: result.outputTokens,
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<LlmBlindSolveResponse> blindSolve({
    required String protocol,
    required String baseUrl,
    required String apiKey,
    required String model,
    required BlindSolvePromptPair prompt,
    double temperature = ValidationSpecConstants.blindSolveTemperature,
    int maxTokens = 16384,
  }) async {
    final stopwatch = Stopwatch()..start();
    final result = await _executeWithRetry(
      protocol: protocol,
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
      systemPrompt: prompt.systemPrompt,
      userPrompt: prompt.userPrompt,
      schemaName: 'blind_solve',
      jsonSchema: blindSolveJsonSchema,
      anthropicJsonHint:
          '請僅輸出單一合法 JSON 物件：{"answer":"A|B|C|D","rationale":"..."}',
    );

    if (!result.succeeded || result.decodedPayload == null) {
      return LlmBlindSolveResponse(
        succeeded: false,
        resolvedModelVersion: result.resolvedModelVersion,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        durationMs: stopwatch.elapsedMilliseconds,
        errorSummary: result.errorSummary ?? 'Pass 2 回傳無效 JSON',
      );
    }

    final payload = result.decodedPayload!;
    final answer = (payload['answer'] ?? '').toString().trim().toUpperCase();
    final rationale = (payload['rationale'] ?? '').toString().trim();
    if (!const {'A', 'B', 'C', 'D'}.contains(answer)) {
      return LlmBlindSolveResponse(
        succeeded: false,
        resolvedModelVersion: result.resolvedModelVersion,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        durationMs: stopwatch.elapsedMilliseconds,
        errorSummary: '回應 JSON 缺少合法 answer 欄位',
      );
    }

    return LlmBlindSolveResponse(
      succeeded: true,
      rawAnswer: answer,
      rationale: rationale.isEmpty ? null : rationale,
      resolvedModelVersion: result.resolvedModelVersion,
      inputTokens: result.inputTokens,
      outputTokens: result.outputTokens,
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<
      ({
        bool succeeded,
        Map<String, dynamic>? decodedPayload,
        String? resolvedModelVersion,
        int inputTokens,
        int outputTokens,
        String? errorSummary,
      })> _executeWithRetry({
    required String protocol,
    required String baseUrl,
    required String apiKey,
    required String model,
    required double temperature,
    required int maxTokens,
    required String systemPrompt,
    required String userPrompt,
    required String schemaName,
    required Map<String, dynamic> jsonSchema,
    required String anthropicJsonHint,
  }) async {
    var allowTemperature = true;
    var useStrictJsonSchema = true;
    var effectiveMaxTokens = maxTokens;
    var networkRetries = 0;

    for (var iteration = 0; iteration < 6; iteration++) {
      try {
        final response = protocol == 'anthropic'
            ? await _sendAnthropicRequest(
                baseUrl: baseUrl,
                apiKey: apiKey,
                model: model,
                temperature: allowTemperature ? temperature : null,
                maxTokens: effectiveMaxTokens,
                systemPrompt: '$systemPrompt\n\n$anthropicJsonHint',
                userPrompt: userPrompt,
              )
            : await _sendOpenAiRequest(
                baseUrl: baseUrl,
                apiKey: apiKey,
                model: model,
                temperature: allowTemperature ? temperature : null,
                maxTokens: effectiveMaxTokens,
                useStrictJsonSchema: useStrictJsonSchema,
                schemaName: schemaName,
                jsonSchema: jsonSchema,
                systemPrompt: systemPrompt,
                userPrompt: userPrompt,
              );

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          final resolvedModel = decoded['model'] as String?;
          final usage = decoded['usage'] as Map<String, dynamic>?;
          final inputTokens = protocol == 'anthropic'
              ? (usage?['input_tokens'] as num?)?.toInt() ?? 0
              : (usage?['prompt_tokens'] as num?)?.toInt() ?? 0;
          final outputTokens = protocol == 'anthropic'
              ? (usage?['output_tokens'] as num?)?.toInt() ?? 0
              : (usage?['completion_tokens'] as num?)?.toInt() ?? 0;

          final rawText = protocol == 'anthropic'
              ? _extractAnthropicText(decoded)
              : _extractOpenAiText(decoded);
          final truncated = protocol == 'anthropic'
              ? decoded['stop_reason'] == 'max_tokens'
              : _extractOpenAiFinishReason(decoded) == 'length';
          Map<String, dynamic>? payload;
          String? parseError;
          try {
            payload = _extractJsonObject(rawText);
          } on FormatException catch (e) {
            parseError = e.message;
          }
          if (payload == null) {
            final reason = truncated
                ? '輸出遭 max_tokens ($effectiveMaxTokens) 截斷，無法解析為 JSON 物件'
                : (parseError != null
                    ? 'JSON 解析失敗: $parseError'
                    : '回應內容無法解析為 JSON 物件');
            return (
              succeeded: false,
              decodedPayload: null,
              resolvedModelVersion: resolvedModel,
              inputTokens: inputTokens,
              outputTokens: outputTokens,
              errorSummary: reason,
            );
          }

          return (
            succeeded: true,
            decodedPayload: payload,
            resolvedModelVersion: resolvedModel,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            errorSummary: null,
          );
        }

        if (response.statusCode == 400) {
          final lower = response.body.toLowerCase();
          if (allowTemperature && lower.contains('temperature')) {
            allowTemperature = false;
            continue;
          }
          if (effectiveMaxTokens > 1024 &&
              (lower.contains('max_tokens') ||
                  lower.contains('max_completion_tokens'))) {
            effectiveMaxTokens = max(1024, effectiveMaxTokens ~/ 2);
            continue;
          }
          if (protocol == 'openai' &&
              useStrictJsonSchema &&
              (lower.contains('json_schema') ||
                  lower.contains('response_format'))) {
            useStrictJsonSchema = false;
            continue;
          }
        }

        if (response.statusCode == 429 || response.statusCode >= 500) {
          if (networkRetries >= 3) {
            return (
              succeeded: false,
              decodedPayload: null,
              resolvedModelVersion: null,
              inputTokens: 0,
              outputTokens: 0,
              errorSummary: 'HTTP ${response.statusCode}（重試次數耗盡）',
            );
          }
          final retryAfterSeconds =
              int.tryParse(response.retryAfterHeader ?? '') ??
                  (1 << networkRetries);
          networkRetries++;
          await _sleep(
            Duration(seconds: min(10, max(1, retryAfterSeconds))),
          );
          continue;
        }

        return (
          succeeded: false,
          decodedPayload: null,
          resolvedModelVersion: null,
          inputTokens: 0,
          outputTokens: 0,
          errorSummary: 'HTTP ${response.statusCode}',
        );
      } on FormatException catch (e) {
        return (
          succeeded: false,
          decodedPayload: null,
          resolvedModelVersion: null,
          inputTokens: 0,
          outputTokens: 0,
          errorSummary: 'JSON 解析失敗: ${e.message}',
        );
      } on TimeoutException catch (e) {
        if (networkRetries >= 3) {
          return (
            succeeded: false,
            decodedPayload: null,
            resolvedModelVersion: null,
            inputTokens: 0,
            outputTokens: 0,
            errorSummary: 'HTTP 請求逾時: ${e.message ?? requestTimeout}',
          );
        }
        final delaySec = min(10, 1 << networkRetries);
        networkRetries++;
        await _sleep(Duration(seconds: delaySec));
      } on SocketException catch (e) {
        if (networkRetries >= 3) {
          return (
            succeeded: false,
            decodedPayload: null,
            resolvedModelVersion: null,
            inputTokens: 0,
            outputTokens: 0,
            errorSummary: '網路連線錯誤: ${e.message}',
          );
        }
        final delaySec = min(10, 1 << networkRetries);
        networkRetries++;
        await _sleep(Duration(seconds: delaySec));
      } on HttpException catch (e) {
        if (networkRetries >= 3) {
          return (
            succeeded: false,
            decodedPayload: null,
            resolvedModelVersion: null,
            inputTokens: 0,
            outputTokens: 0,
            errorSummary: 'HTTP 例外: ${e.message}',
          );
        }
        final delaySec = min(10, 1 << networkRetries);
        networkRetries++;
        await _sleep(Duration(seconds: delaySec));
      } catch (e) {
        return (
          succeeded: false,
          decodedPayload: null,
          resolvedModelVersion: null,
          inputTokens: 0,
          outputTokens: 0,
          errorSummary: '未預期錯誤: $e',
        );
      }
    }

    return (
      succeeded: false,
      decodedPayload: null,
      resolvedModelVersion: null,
      inputTokens: 0,
      outputTokens: 0,
      errorSummary: '重試次數耗盡',
    );
  }

  Future<_HttpResponseData> _sendOpenAiRequest({
    required String baseUrl,
    required String apiKey,
    required String model,
    required double? temperature,
    required int maxTokens,
    required bool useStrictJsonSchema,
    required String schemaName,
    required Map<String, dynamic> jsonSchema,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final cleaned = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final endpoint = cleaned.endsWith('/chat/completions')
        ? cleaned
        : '$cleaned/chat/completions';
    final uri = Uri.parse(endpoint);

    final request = await _httpClient.postUrl(uri).timeout(requestTimeout);
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');

    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ],
      'max_tokens': maxTokens,
      if (useStrictJsonSchema)
        'response_format': {
          'type': 'json_schema',
          'json_schema': {
            'name': schemaName,
            'strict': true,
            'schema': jsonSchema,
          },
        }
      else
        'response_format': {'type': 'json_object'},
      if (temperature != null) 'temperature': temperature,
    };

    request.write(jsonEncode(body));
    final response = await request.close().timeout(requestTimeout);
    final responseBody =
        await response.transform(utf8.decoder).join().timeout(requestTimeout);
    return _HttpResponseData(
      statusCode: response.statusCode,
      body: responseBody,
      retryAfterHeader: response.headers.value('retry-after'),
    );
  }

  Future<_HttpResponseData> _sendAnthropicRequest({
    required String baseUrl,
    required String apiKey,
    required String model,
    required double? temperature,
    required int maxTokens,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final cleaned = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final String endpoint;
    if (cleaned.endsWith('/v1/messages')) {
      endpoint = cleaned;
    } else if (cleaned.endsWith('/v1')) {
      endpoint = '$cleaned/messages';
    } else {
      endpoint = '$cleaned/v1/messages';
    }
    final uri = Uri.parse(endpoint);

    final request = await _httpClient.postUrl(uri).timeout(requestTimeout);
    request.headers.contentType = ContentType.json;
    request.headers.set('x-api-key', apiKey);
    request.headers.set('anthropic-version', '2023-06-01');

    final body = <String, dynamic>{
      'model': model,
      'max_tokens': maxTokens,
      'system': systemPrompt,
      'messages': [
        {'role': 'user', 'content': userPrompt},
      ],
      if (temperature != null) 'temperature': temperature,
    };

    request.write(jsonEncode(body));
    final response = await request.close().timeout(requestTimeout);
    final responseBody =
        await response.transform(utf8.decoder).join().timeout(requestTimeout);
    return _HttpResponseData(
      statusCode: response.statusCode,
      body: responseBody,
      retryAfterHeader: response.headers.value('retry-after'),
    );
  }

  static String? _extractOpenAiFinishReason(Map<String, dynamic> decoded) {
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty || choices.first is! Map) return null;
    return (choices.first as Map)['finish_reason']?.toString();
  }

  static String _extractOpenAiText(Map<String, dynamic> decoded) {
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty || choices.first is! Map) return '';
    final message = (choices.first as Map)['message'] as Map?;
    return (message?['content'] ?? '').toString();
  }

  static String _extractAnthropicText(Map<String, dynamic> decoded) {
    final blocks = decoded['content'] as List<dynamic>? ?? const [];
    final buffer = StringBuffer();
    for (final block in blocks) {
      if (block is Map && block['type'] == 'text') {
        buffer.write(block['text'] ?? '');
      }
    }
    return buffer.toString();
  }

  static Map<String, dynamic>? _extractJsonObject(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final direct = jsonDecode(trimmed);
        if (direct is Map) {
          return direct.map((k, v) => MapEntry(k.toString(), v));
        }
      } on FormatException {}
    }
    var candidate = trimmed;
    final fenceMatch = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(trimmed);
    if (fenceMatch != null) {
      candidate = (fenceMatch.group(1) ?? '').trim();
    } else {
      final start = trimmed.indexOf('{');
      final end = trimmed.lastIndexOf('}');
      if (start != -1 && end > start) {
        candidate = trimmed.substring(start, end + 1);
      }
    }
    final decoded = jsonDecode(candidate);
    if (decoded is! Map) return null;
    return decoded.map((k, v) => MapEntry(k.toString(), v));
  }

  static ({
    String stemMd,
    List<ValidationOptionInput> options,
    String answer,
    String explanationMd,
    String? anchorQuote,
  })? _extractQuestionPayload(Map<String, dynamic> map) {
    Map<String, dynamic> target = map;
    if (!target.containsKey('stemMd') && target['questions'] is List) {
      final list = target['questions'] as List<dynamic>;
      if (list.isNotEmpty && list.first is Map) {
        target = (list.first as Map).map((k, v) => MapEntry(k.toString(), v));
      }
    }

    final stemMd = (target['stemMd'] ?? '').toString().trim();
    final answer = (target['answer'] ?? '').toString().trim().toUpperCase();
    final explanationMd = (target['explanationMd'] ?? '').toString().trim();
    final anchorQuoteRaw = (target['anchorQuote'] ?? '').toString().trim();
    final rawOptions = target['options'] as List<dynamic>? ?? const [];
    final options = <ValidationOptionInput>[];
    for (final rawOpt in rawOptions) {
      if (rawOpt is Map) {
        options.add(
          ValidationOptionInput(
            key: (rawOpt['key'] ?? '').toString().trim().toUpperCase(),
            textMd: (rawOpt['textMd'] ?? '').toString().trim(),
          ),
        );
      }
    }

    if (stemMd.isEmpty || options.isEmpty || answer.isEmpty) {
      return null;
    }

    return (
      stemMd: stemMd,
      options: List<ValidationOptionInput>.unmodifiable(options),
      answer: answer,
      explanationMd: explanationMd,
      anchorQuote: anchorQuoteRaw.isEmpty ? null : anchorQuoteRaw,
    );
  }
}
