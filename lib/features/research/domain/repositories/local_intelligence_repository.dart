import '../use_cases/interpret_copilot.dart';
import 'composition_repository.dart';

abstract interface class LocalIntelligenceRepository
    implements CompositionRepository {
  String get label;
  Future<String> status();
  Future<String> prepare();
  Future<CopilotRequest?> interpret(String prompt, bool Function() allowed);
}
