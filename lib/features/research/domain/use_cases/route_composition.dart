import 'dart:async';

import 'package:genkit/genkit.dart';

import '../entities/composition_plan.dart';
import '../entities/composition_input.dart';
import '../entities/intelligence_preferences.dart';
import '../repositories/composition_repository.dart';
import '../repositories/local_intelligence_repository.dart';
import 'interpret_copilot.dart';
import '../entities/public_model_query.dart';
import '../repositories/public_model_repository.dart';
import '../entities/character.dart';
import 'choose_composition.dart';

class RoutedComposition {
  const RoutedComposition(this.plan, this.engine);
  final CompositionPlan plan;
  final String engine;
}

/// One generation may run at a time, including after a timeout, until the
/// underlying provider completes. Revocation invalidates all later work.
enum CloudFailure { permission, quota, timeout, unavailable }

class RouteComposition {
  RouteComposition(this.cloud, this.local);
  final CompositionRepository cloud;
  final LocalIntelligenceRepository local;
  bool _busy = false;
  CloudFailure? lastCloudFailure;
  void Function()? _cancelCurrent;

  void cancel() => _cancelCurrent?.call();

  Future<RoutedComposition?> execute({
    required IntelligencePreferences preferences,
    required bool publicData,
    required bool online,
    required CompositionInput input,
    required bool Function() allowed,
  }) async {
    if (!allowed() ||
        _busy ||
        !publicData ||
        !online ||
        input.count < 1 ||
        preferences.mode == IntelligenceMode.rules) {
      return null;
    }
    final useCloud =
        preferences.cloudConsent &&
        (preferences.mode == IntelligenceMode.cloud ||
            (preferences.mode == IntelligenceMode.automatic &&
                input.intent == 'compare'));
    final useLocal =
        preferences.mode == IntelligenceMode.local ||
        preferences.mode == IntelligenceMode.cloud ||
        (preferences.mode == IntelligenceMode.automatic &&
            input.intent == 'compare');
    if (!useCloud && !useLocal) return null;
    _busy = true;
    var active = true;
    CompositionRepository? current;
    bool isAllowed() => active && allowed();
    void stop() {
      active = false;
      final provider = current;
      if (provider != null) {
        unawaited(provider.cancel().catchError((Object _) {}));
      }
    }

    _cancelCurrent = stop;
    Future<RoutedComposition?> run() async {
      if (useCloud && isAllowed()) {
        current = cloud;
        try {
          final plan = await ChooseComposition(cloud).execute(input, isAllowed);
          if (plan != null && isAllowed()) {
            return RoutedComposition(plan, 'Gemini · nube');
          }
        } catch (_) {
          /* Try the local provider when still authorized. */
        }
      }
      if (useLocal && isAllowed()) {
        current = local;
        try {
          final plan = await ChooseComposition(local).execute(input, isAllowed);
          if (plan != null && isAllowed()) {
            return RoutedComposition(plan, local.label);
          }
        } catch (_) {
          /* Deterministic fallback is always available. */
        }
      }
      return null;
    }

    final work = run();
    work.then(
      (_) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
      onError: (Object error, StackTrace stackTrace) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
    );
    try {
      return await work.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          stop();
          return null;
        },
      );
    } finally {
      work.then(
        (_) {
          _busy = false;
          if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
        },
        onError: (Object error, StackTrace stackTrace) {
          _busy = false;
          if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
        },
      );
    }
  }

  Future<PublicModelResult?> queryPublic({
    required IntelligencePreferences preferences,
    required bool online,
    required PublicModelQuery query,
    required Future<List<Character>?> Function(String, List<String>) read,
    required bool Function() allowed,
  }) async {
    if (_busy ||
        !allowed() ||
        !online ||
        !preferences.cloudConsent ||
        (preferences.mode != IntelligenceMode.cloud &&
            preferences.mode != IntelligenceMode.automatic) ||
        cloud is! PublicModelRepository) {
      return null;
    }
    _busy = true;
    lastCloudFailure = null;
    var active = true;
    bool isAllowed() => active && allowed();
    void stop() {
      active = false;
      unawaited(cloud.cancel().catchError((Object _) {}));
    }

    _cancelCurrent = stop;
    final work = (cloud as PublicModelRepository).queryPublic(
      query,
      read,
      isAllowed,
    );
    work.then(
      (_) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
      onError: (Object error, StackTrace stackTrace) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
    );
    try {
      final result = await work.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          lastCloudFailure = CloudFailure.timeout;
          stop();
          return null;
        },
      );
      return isAllowed() ? result : null;
    } on GenkitException catch (error) {
      lastCloudFailure = switch (error.status) {
        StatusCode.permissionDenied => CloudFailure.permission,
        StatusCode.resourceExhausted => CloudFailure.quota,
        StatusCode.deadlineExceeded => CloudFailure.timeout,
        _ => CloudFailure.unavailable,
      };
      return null;
    } catch (_) {
      lastCloudFailure = CloudFailure.unavailable;
      return null;
    }
  }

  Future<CopilotRequest?> interpretLocal({
    required IntelligencePreferences preferences,
    required String prompt,
    required bool Function() allowed,
  }) async {
    if (_busy ||
        !allowed() ||
        prompt.trim().isEmpty ||
        prompt.length > 120 ||
        (preferences.mode != IntelligenceMode.local &&
            preferences.mode != IntelligenceMode.automatic)) {
      return null;
    }
    _busy = true;
    var active = true;
    bool isAllowed() => active && allowed();
    void stop() {
      active = false;
      unawaited(local.cancel().catchError((Object _) {}));
    }

    _cancelCurrent = stop;
    final work = local.interpret(prompt, isAllowed);
    work.then(
      (_) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
      onError: (Object error, StackTrace stackTrace) {
        _busy = false;
        if (identical(_cancelCurrent, stop)) _cancelCurrent = null;
      },
    );
    try {
      final result = await work.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          lastCloudFailure = CloudFailure.timeout;
          stop();
          return null;
        },
      );
      return isAllowed() ? result : null;
    } on GenkitException catch (error) {
      lastCloudFailure = switch (error.status) {
        StatusCode.permissionDenied => CloudFailure.permission,
        StatusCode.resourceExhausted => CloudFailure.quota,
        StatusCode.deadlineExceeded => CloudFailure.timeout,
        _ => CloudFailure.unavailable,
      };
      return null;
    } catch (_) {
      lastCloudFailure = CloudFailure.unavailable;
      return null;
    }
  }
}
