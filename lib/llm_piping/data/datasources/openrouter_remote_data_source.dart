import 'dart:async';

import 'package:dio/dio.dart';

/// # Why this file only moves bytes
///
/// Its entire job is: build a request, send it, hand back the model's reply
/// as a plain string. It does not know what an atom is and never inspects the
/// words it carries.
///
/// Keeping transport and meaning apart is what makes both testable. The
/// wording of the instruction can be tuned without touching networking, and
/// networking can be exercised without caring what was said.
abstract interface class OpenRouterRemoteDataSource {
  /// Returns the assistant's raw reply text.
  ///
  /// Throws [DioException] on any transport or server problem; the repository
  /// above translates those into the app's shared vocabulary.
  ///
  /// [abort] is GRIOT's SIGPIPE. When it completes, the request in flight is
  /// abandoned upstream rather than left to finish into a screen nobody is
  /// reading. It is a plain `Future` on purpose: cancellation is a concept the
  /// domain owns, and the fact that Dio spells it `CancelToken` should not
  /// reach past this file.
  Future<String> complete({
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required String userPrompt,
    Future<void>? abort,
  });
}

class DioOpenRouterDataSource implements OpenRouterRemoteDataSource {
  DioOpenRouterDataSource(this._dio);

  final Dio _dio;

  static const String endpoint = 'https://openrouter.ai/api/v1/chat/completions';

  @override
  Future<String> complete({
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required String userPrompt,
    Future<void>? abort,
  }) async {
    final cancel = CancelToken();
    unawaited(
      abort?.then((_) {
        if (!cancel.isCancelled) cancel.cancel('SIGPIPE');
      }) ??
          Future<void>.value(),
    );

    final response = await _dio.post<Map<String, dynamic>>(
      endpoint,
      cancelToken: cancel,
      options: Options(
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          // OpenRouter uses these two to attribute traffic on its dashboard.
          // They are optional, but sending them means the user can see which
          // of their tools spent what.
          'HTTP-Referer': 'https://github.com/open-griot',
          'X-Title': 'GRIOT',
        },
      ),
      data: {
        'model': modelId,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        // Extraction is a reading task, not a writing one. A low temperature
        // asks the model to report what is there rather than embellish it.
        'temperature': 0.2,
      },
    );

    return _firstMessageContent(response.data);
  }

  /// Digs the reply text out of OpenRouter's envelope.
  ///
  /// The shape is checked at every step instead of assumed. A gateway that
  /// returns an error page, or a model that answers with no choices at all,
  /// should produce a sentence the user can act on — not a crash deep inside
  /// a chain of casts.
  String _firstMessageContent(Map<String, dynamic>? body) {
    if (body == null) {
      throw const FormatException('OpenRouter returned an empty response.');
    }

    // When something is wrong with the key, the model id or the account,
    // OpenRouter still answers with 200 and puts the reason in here.
    final error = body['error'];
    if (error is Map && error['message'] is String) {
      throw FormatException(error['message'] as String);
    }

    final choices = body['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const FormatException('OpenRouter returned no choices.');
    }

    final message = (choices.first as Map)['message'];
    if (message is! Map) {
      throw const FormatException('OpenRouter returned no message.');
    }

    final content = message['content'];
    if (content is! String || content.trim().isEmpty) {
      throw const FormatException('The model replied with nothing.');
    }

    return content;
  }
}
