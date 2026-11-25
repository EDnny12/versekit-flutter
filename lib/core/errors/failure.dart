enum FailureCode {
  invalidInput,
  invalidCode,
  storage,
  network,
  invalidData,
  unavailable,
}

final class Failure implements Exception {
  const Failure(this.code);
  final FailureCode code;
}
