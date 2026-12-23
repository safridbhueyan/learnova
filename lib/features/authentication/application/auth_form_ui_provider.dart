import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/enums.dart';

enum AuthFormMode {
  signIn,
  register,
  forgotPassword,
  resetPassword,
  verifyEmail,
}

class AuthFormUiState {
  final AuthFormMode mode;
  final UserRole selectedRole;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;
  final String pendingVerificationEmail;

  const AuthFormUiState({
    this.mode = AuthFormMode.signIn,
    this.selectedRole = UserRole.student,
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
    this.pendingVerificationEmail = '',
  });

  AuthFormUiState copyWith({
    AuthFormMode? mode,
    UserRole? selectedRole,
    bool? isSubmitting,
    String? errorMessage,
    String? infoMessage,
    String? pendingVerificationEmail,
    bool clearMessages = false,
  }) {
    return AuthFormUiState(
      mode: mode ?? this.mode,
      selectedRole: selectedRole ?? this.selectedRole,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearMessages ? null : (infoMessage ?? this.infoMessage),
      pendingVerificationEmail:
          pendingVerificationEmail ?? this.pendingVerificationEmail,
    );
  }
}

class AuthFormUiNotifier extends AutoDisposeNotifier<AuthFormUiState> {
  @override
  AuthFormUiState build() => const AuthFormUiState();

  void setMode(AuthFormMode mode) {
    state = state.copyWith(mode: mode, clearMessages: true);
  }

  void setRole(UserRole role) {
    if (role == UserRole.admin) return;
    state = state.copyWith(selectedRole: role, clearMessages: true);
  }

  void setSubmitting(bool submitting) {
    state = state.copyWith(
      isSubmitting: submitting,
      clearMessages: submitting,
    );
  }

  void showError(String message) {
    state = state.copyWith(
      isSubmitting: false,
      errorMessage: message,
      infoMessage: null,
    );
  }

  void showInfo(String message, {AuthFormMode? nextMode, String? email}) {
    state = state.copyWith(
      isSubmitting: false,
      mode: nextMode ?? state.mode,
      pendingVerificationEmail: email ?? state.pendingVerificationEmail,
      infoMessage: message,
      errorMessage: null,
    );
  }

  void clearMessages() {
    state = state.copyWith(clearMessages: true);
  }
}

final authFormUiProvider =
    NotifierProvider.autoDispose<AuthFormUiNotifier, AuthFormUiState>(
      AuthFormUiNotifier.new,
    );
