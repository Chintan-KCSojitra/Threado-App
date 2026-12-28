abstract class LoginState {}

class LoginInitialState extends LoginState {}

class LoadingState extends LoginState {}

class SuccessState extends LoginState {
  SuccessState(this.phoneNumber);

  final String phoneNumber;
}

class ErrorState extends LoginState {
  ErrorState({required this.message});

  final String message;
}
