abstract class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

class ConnectionFailure extends Failure {
  const ConnectionFailure([super.message = "No internet connection"]);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = "An unexpected error occurred"]);
}
