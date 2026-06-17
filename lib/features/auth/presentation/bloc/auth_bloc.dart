import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/sign_up.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required SignIn signIn,
    required SignUp signUp,
    required SignOut signOut,
  })  : _signIn = signIn,
        _signUp = signUp,
        _signOut = signOut,
        super(const AuthState()) {
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthErrorCleared>(_onErrorCleared);
  }

  final SignIn _signIn;
  final SignUp _signUp;
  final SignOut _signOut;

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) {
    return _runSubmission(
      emit,
      () async {
        await _signIn(
          email: event.email,
          password: event.password,
        );
      },
    );
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) {
    return _runSubmission(
      emit,
      () async {
        await _signUp(
          email: event.email,
          password: event.password,
          displayName: event.displayName,
        );
      },
    );
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) {
    return _runSubmission(emit, () async {
      await _signOut();
    });
  }

  void _onErrorCleared(
    AuthErrorCleared event,
    Emitter<AuthState> emit,
  ) {
    emit(state.copyWith(clearErrorMessage: true));
  }

  Future<void> _runSubmission(
    Emitter<AuthState> emit,
    Future<void> Function() action,
  ) async {
    if (state.isSubmitting) {
      return;
    }

    emit(
      state.copyWith(
        status: AuthSubmissionStatus.submitting,
        clearErrorMessage: true,
      ),
    );

    try {
      await action();
      emit(
        state.copyWith(
          status: AuthSubmissionStatus.success,
          clearErrorMessage: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          status: AuthSubmissionStatus.failure,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AuthSubmissionStatus.failure,
          errorMessage: 'Da co loi xay ra. Vui long thu lai.',
        ),
      );
    }
  }
}
