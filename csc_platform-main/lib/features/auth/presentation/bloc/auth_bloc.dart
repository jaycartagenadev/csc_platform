import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/login_with_student_id_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Authentication BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final LoginWithStudentIdUseCase loginWithStudentIdUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;

  AuthBloc({
    required this.loginUseCase,
    required this.loginWithStudentIdUseCase,
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
  }) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLoginWithStudentIdRequested>(_onLoginWithStudentIdRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthGuestLoginRequested>(_onGuestLoginRequested);
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    final result = await getCurrentUserUseCase();

    result.fold(
      (failure) => emit(const AuthUnauthenticated()),
      (user) => emit(AuthAuthenticated(user: user)),
    );
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    final result = await loginUseCase(
      LoginParams(email: event.email, password: event.password),
    );

    result.fold(
      (failure) => emit(AuthError(message: failure.message)),
      (authResult) => emit(AuthAuthenticated(user: authResult.user)),
    );
  }

  Future<void> _onLoginWithStudentIdRequested(
    AuthLoginWithStudentIdRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    final result = await loginWithStudentIdUseCase(
      LoginWithStudentIdParams(studentId: event.studentId, password: event.password),
    );

    result.fold(
      (failure) => emit(AuthError(message: failure.message)),
      (authResult) => emit(AuthAuthenticated(user: authResult.user)),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    final result = await logoutUseCase();

    result.fold(
      (failure) => emit(const AuthUnauthenticated()),
      (_) => emit(const AuthUnauthenticated()),
    );
  }

  void _onGuestLoginRequested(
    AuthGuestLoginRequested event,
    Emitter<AuthState> emit,
  ) {
    // Create a guest user for limited access
    final guestUser = User(
      id: 'guest',
      email: 'guest@csc.edu',
      firstName: 'Guest',
      lastName: 'User',
      role: UserRole.guest,
      createdAt: DateTime.now(),
    );
    emit(AuthAuthenticated(user: guestUser));
  }
}
