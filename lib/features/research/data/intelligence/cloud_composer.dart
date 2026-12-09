import 'dart:convert';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:genkit/genkit.dart';
import 'package:genkit_firebase_ai/genkit_firebase_ai.dart';
import 'package:schemantic/schemantic.dart';

import '../../domain/entities/composition_plan.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/public_model_query.dart';
import '../../domain/repositories/public_model_repository.dart';
import '../../domain/entities/composition_input.dart';
import '../../domain/repositories/composition_repository.dart';

/// Initializes only after explicit profile consent and an eligible public query.
class CloudComposer implements CompositionRepository, PublicModelRepository {
  static CloudGenerationException _failure(Object? cause) {
    final status = cause is GenkitException ? cause.status : null;
    return CloudGenerationException(switch (status) {
      StatusCode.permissionDenied => CloudFailure.permission,
      StatusCode.resourceExhausted => CloudFailure.quota,
      StatusCode.deadlineExceeded => CloudFailure.timeout,
      _ => CloudFailure.unavailable,
    });
  }

  static void checkResult(GenerateResult<dynamic> response) {
    if (response.finishReason == FinishReason.failed) {
      throw _failure(response.cause);
    }
  }

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.8-flash',
  );
  static bool get configured =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _senderId.isNotEmpty &&
      _projectId.isNotEmpty;
  Future<Genkit>? _initializing;
  CancellationController? _cancellation;

  @override
  Future<void> cancel() async {
    _cancellation?.cancel();
  }

  List<Map<String, String>>? _facts;
  bool Function()? _allowed;
  int _toolCalls = 0;
  PublicModelQuery? _publicQuery;
  Future<List<Character>?> Function(String, List<String>)? _publicRead;
  List<Character>? _publicCharacters;
  String? _publicIntent;

  Future<Genkit> _initialize() async {
    if (!configured) throw StateError('Firebase is not configured');
    final app = await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
      ),
    );
    await FirebaseAppCheck.instanceFor(app: app).activate(
      providerAndroid: const AndroidPlayIntegrityProvider(),
      providerApple: const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
    final ai = Genkit(plugins: [firebaseAI(app: app)]);
    ai.defineTool(
      name: 'readPublicCatalogFacts',
      description:
          'Read the verified public catalog facts for this request, once.',
      inputSchema: SchemanticType.from<Map<String, dynamic>>(
        jsonSchema: {
          'type': 'object',
          'properties': <String, Object>{},
          'additionalProperties': false,
        },
        parse: (json) => (json as Map).cast<String, dynamic>(),
      ),
      fn: (arguments, _) async {
        if (arguments.isNotEmpty ||
            _allowed?.call() != true ||
            _facts == null ||
            _toolCalls++ != 0) {
          throw StateError('Public facts unavailable');
        }
        return .response(jsonEncode(_facts));
      },
    );
    ai.defineTool(
      name: 'readPublicCharacters',
      description: 'Read one or two authorized public catalog characters for search or comparison.',
      inputSchema: SchemanticType.from<Map<String, dynamic>>(
        jsonSchema: {
          'type': 'object',
          'properties': {
            'intent': {
              'type': 'string',
              'enum': ['search', 'compare'],
            },
            'names': {
              'type': 'array',
              'items': {'type': 'string'},
              'minItems': 1,
              'maxItems': 2,
            },
          },
          'required': ['intent', 'names'],
          'additionalProperties': false,
        },
        parse: (json) => (json as Map).cast<String, dynamic>(),
      ),
      fn: (arguments, _) async {
        final intent = arguments['intent'];
        final rawNames = arguments['names'];
        final query = _publicQuery;
        if (_allowed?.call() != true ||
            query == null ||
            _publicRead == null ||
            _toolCalls++ != 0 ||
            arguments.length != 2 ||
            (intent != 'search' && intent != 'compare') ||
            rawNames is! List ||
            rawNames.any((n) => n is! String) ||
            rawNames.length != (intent == 'compare' ? 2 : 1)) {
          throw StateError('Public read unavailable');
        }
        final names = rawNames.cast<String>();
        if (!query.authorizes(intent, names)) {
          throw StateError('Invalid public read');
        }
        final characters = await _publicRead!(intent as String, names);
        if (_allowed?.call() != true ||
            characters == null ||
            !query.verifies(characters, {
              for (final c in characters) c.name: c,
            })) {
          throw StateError('Public facts unavailable');
        }
        final facts = CompositionInput.fromPublic(intent, characters);
        if (facts == null) throw StateError('Invalid public facts');
        _publicIntent = intent;
        _publicCharacters = characters;
        return .response(jsonEncode(facts.facts));
      },
    );
    return ai;
  }

  @override
  Future<PublicModelResult?> queryPublic(
    PublicModelQuery query,
    Future<List<Character>?> Function(String, List<String>) read,
    bool Function() allowed,
  ) async {
    late final Genkit ai;
    try {
      ai = await (_initializing ??= _initialize());
    } catch (error) {
      _initializing = null;
      throw _failure(error);
    }
    if (!allowed()) return null;
    _publicQuery = query;
    _publicRead = read;
    _allowed = allowed;
    _toolCalls = 0;
    final cancellation = CancellationController();
    _cancellation = cancellation;
    try {
      final response = await ai.generate(
        model: firebaseAI.gemini(_model),
        system: 'Choose search or compare for the public request. Call readPublicCharacters once using only the provided canonical names. Use the returned facts to choose list or summary and source or reverse. Return JSON with exactly intent, layout, order. Never supply facts or actions.',
        prompt:
            'Public request: ${query.text}. Allowed names: ${query.names.join(", ")}.',
        toolNames: ['readPublicCharacters'],
        maxTurns: 2,
        cancel: cancellation.token,
        config: GeminiOptions(
          maxOutputTokens: 128,
          responseMimeType: 'application/json',
          responseJsonSchema: {
            'type': 'object',
            'properties': {
              'intent': {
                'type': 'string',
                'enum': ['search', 'compare'],
              },
              'layout': {
                'type': 'string',
                'enum': ['list', 'summary'],
              },
              'order': {
                'type': 'string',
                'enum': ['source', 'reverse'],
              },
            },
            'required': ['intent', 'layout', 'order'],
            'additionalProperties': false,
          },
        ),
      );
      checkResult(response);
      if (!allowed() ||
          _toolCalls != 1 ||
          _publicIntent == null ||
          _publicCharacters == null ||
          response.finishReason == FinishReason.aborted) {
        return null;
      }
      if (_publicIntent != query.intent) return null;
      final plan = CompositionPlan.parse(response.text, query.intent);
      return plan == null ? null : PublicModelResult(_publicCharacters!, plan);
    } on GenkitException catch (error) {
      throw _failure(error);
    } on StateError catch (error) {
      throw _failure(error);
    } finally {
      _publicQuery = null;
      _publicRead = null;
      _publicCharacters = null;
      _publicIntent = null;
      _allowed = null;
      if (identical(_cancellation, cancellation)) _cancellation = null;
    }
  }

  @override
  Future<CompositionPlan?> compose(
    CompositionInput input,
    bool Function() allowed,
  ) async {
    late final Genkit ai;
    try {
      ai = await (_initializing ??= _initialize());
    } catch (error) {
      _initializing = null;
      throw _failure(error);
    }
    if (!allowed()) return null;
    // Only a reconstructed public question and verified catalog facts cross this boundary.
    _facts = input.facts;
    _allowed = allowed;
    _toolCalls = 0;
    final cancellation = CancellationController();
    _cancellation = cancellation;
    try {
      final response = await ai.generate(
        model: firebaseAI.gemini(_model),
        system: 'Interpret the public catalog request using only the verified facts returned by readPublicCatalogFacts, which you must call once. Return exactly the declared JSON fields. Select statusInsight only when supported by the facts: single_alive, single_dead or single_unknown for one character; same_alive, same_dead, different or unknown for two. Otherwise use none. Choose list or summary and source or reverse for presentation. Never invent facts, IDs, URLs or actions.',
        prompt: input.question,
        toolNames: ['readPublicCatalogFacts'],
        maxTurns: 2,
        cancel: cancellation.token,
        config: GeminiOptions(
          maxOutputTokens: 128,
          responseMimeType: 'application/json',
          responseJsonSchema: {
            'type': 'object',
            'properties': {
              'intent': {
                'type': 'string',
                'enum': ['search', 'compare'],
              },
              'layout': {
                'type': 'string',
                'enum': ['list', 'summary'],
              },
              'order': {
                'type': 'string',
                'enum': ['source', 'reverse'],
              },
              'statusInsight': {
                'type': 'string',
                'enum': [
                  'none',
                  'single_alive',
                  'single_dead',
                  'single_unknown',
                  'same_alive',
                  'same_dead',
                  'different',
                  'unknown',
                ],
              },
            },
            'required': ['intent', 'layout', 'order', 'statusInsight'],
            'additionalProperties': false,
          },
        ),
      );
      checkResult(response);
      if (response.finishReason == FinishReason.aborted) {
        return null;
      }
      if (!allowed() || _toolCalls != 1) return null;
      return CompositionPlan.parse(response.text, input.intent);
    } on GenkitException catch (error) {
      throw _failure(error);
    } finally {
      _facts = null;
      _allowed = null;
      if (identical(_cancellation, cancellation)) _cancellation = null;
    }
  }
}
