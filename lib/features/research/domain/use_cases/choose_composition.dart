import '../entities/composition_input.dart';
import '../entities/composition_plan.dart';
import '../repositories/composition_repository.dart';

class ChooseComposition {
  const ChooseComposition(this.repository);
  final CompositionRepository repository;

  Future<CompositionPlan?> execute(
    CompositionInput input,
    bool Function() allowed,
  ) => repository.compose(input, allowed);
}
