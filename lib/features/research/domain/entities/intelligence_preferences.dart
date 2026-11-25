import 'package:freezed_annotation/freezed_annotation.dart';

part 'intelligence_preferences.freezed.dart';

enum IntelligenceMode { automatic, local, cloud, rules }

@freezed
abstract class IntelligencePreferences with _$IntelligencePreferences {
  const factory IntelligencePreferences({
    @Default(IntelligenceMode.automatic) IntelligenceMode mode,
    @Default(false) bool cloudConsent,
  }) = _IntelligencePreferences;
}
