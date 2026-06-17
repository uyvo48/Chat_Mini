enum AuthSubmissionStatus {
  initial,
  submitting,
  success,
  failure,
}

class AuthState {
  const AuthState({
    this.status = AuthSubmissionStatus.initial,
    this.errorMessage,
  });

  final AuthSubmissionStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == AuthSubmissionStatus.submitting;
  bool get hasFailure => status == AuthSubmissionStatus.failure;

  AuthState copyWith({
    AuthSubmissionStatus? status,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage:
          clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}
