/// Typed domain validation errors and result wrapper for ISO 286 calculations.
library;

/// Base type for all ISO 286 domain validation errors.
sealed class Iso286ValidationError {
  const Iso286ValidationError(this.message);

  /// Human-readable description of the validation failure.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Returned when a nominal diameter violates ISO 286 v1 bounds (`0 < D <= 500 mm`)
/// or is not a finite number (`NaN` / `Infinity`).
final class InvalidNominalDiameterError extends Iso286ValidationError {
  const InvalidNominalDiameterError({
    required this.nominalMm,
    required String message,
  }) : super(message);

  /// The invalid nominal diameter input in millimeters.
  final double nominalMm;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidNominalDiameterError &&
          (nominalMm.isNaN
              ? other.nominalMm.isNaN
              : nominalMm == other.nominalMm) &&
          message == other.message;

  @override
  int get hashCode => Object.hash(nominalMm.isNaN ? 0 : nominalMm, message);
}

/// Returned when a tolerance class string designation cannot be parsed.
final class InvalidToleranceClassError extends Iso286ValidationError {
  const InvalidToleranceClassError({
    required this.input,
    required String message,
  }) : super(message);

  /// The raw invalid tolerance class string.
  final String input;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidToleranceClassError &&
          input == other.input &&
          message == other.message;

  @override
  int get hashCode => Object.hash(input, message);
}

/// Returned when a tolerance class (deviation + IT grade) is not defined by
/// ISO 286-1 for the requested nominal diameter.
final class UnsupportedToleranceCombinationError extends Iso286ValidationError {
  const UnsupportedToleranceCombinationError({
    required this.nominalMm,
    required this.designation,
    required String message,
  }) : super(message);

  /// Nominal diameter in millimeters.
  final double nominalMm;

  /// Tolerance class designation (e.g. `A11`, `J5`, `T7`, `CD7`).
  final String designation;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnsupportedToleranceCombinationError &&
          nominalMm == other.nominalMm &&
          designation == other.designation &&
          message == other.message;

  @override
  int get hashCode => Object.hash(nominalMm, designation, message);
}

/// Returned when a fit calculation is requested with neither a hole nor a shaft.
final class MissingFeatureSelectionError extends Iso286ValidationError {
  const MissingFeatureSelectionError()
    : super('At least one hole or shaft tolerance class must be provided.');

  @override
  bool operator ==(Object other) => other is MissingFeatureSelectionError;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Discriminated union representing either a successful ISO 286 calculation or
/// a typed domain validation error.
sealed class Iso286Result<T> {
  const Iso286Result();

  /// Returns `true` when this result holds a valid value.
  bool get isSuccess => this is Iso286Success<T>;

  /// Returns `true` when this result holds a validation error.
  bool get isFailure => this is Iso286Failure<T>;

  /// Returns the value if successful, or `null` on failure.
  T? get valueOrNull => switch (this) {
    Iso286Success<T>(value: final v) => v,
    Iso286Failure<T>() => null,
  };

  /// Returns the error if failed, or `null` on success.
  Iso286ValidationError? get errorOrNull => switch (this) {
    Iso286Success<T>() => null,
    Iso286Failure<T>(error: final e) => e,
  };

  /// Pattern-matching helper for handling both branches exhaustively.
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Iso286ValidationError error) onFailure,
  }) => switch (this) {
    Iso286Success<T>(value: final v) => onSuccess(v),
    Iso286Failure<T>(error: final e) => onFailure(e),
  };
}

/// Successful ISO 286 calculation result.
final class Iso286Success<T> extends Iso286Result<T> {
  const Iso286Success(this.value);

  /// The computed domain value.
  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Iso286Success<T> && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Iso286Success($value)';
}

/// Failed ISO 286 calculation result carrying a typed validation error.
final class Iso286Failure<T> extends Iso286Result<T> {
  const Iso286Failure(this.error);

  /// The typed domain validation error.
  final Iso286ValidationError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Iso286Failure<T> && error == other.error;

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'Iso286Failure($error)';
}
