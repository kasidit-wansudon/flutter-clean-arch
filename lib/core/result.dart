/// Everything that can go wrong and that the user is told about. The words for
/// it live in the presentation layer, in every language the app speaks.
enum Failure {
  offline,
  wrongCredentials,
  sessionOver,
  invalidEmail,
  emptyPassword,
  invalidName,
  server,
  unreadable,
}

/// The outcome of an operation that is expected to fail now and then. The
/// compiler makes sure that a `switch` looks at both cases.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}
