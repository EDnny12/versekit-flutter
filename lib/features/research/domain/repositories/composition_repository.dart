import '../entities/composition_input.dart';
import '../entities/composition_plan.dart';

abstract interface class CompositionRepository {
  Future<void> cancel();
  Future<CompositionPlan?> compose(
    CompositionInput input,
    bool Function() allowed,
  );
}
