part of 'authentication_cubit.dart';

sealed class AuthenticationState {
  const AuthenticationState();

  bool get isAuthenticated => this is Authenticated;
}

class Unauthenticated extends AuthenticationState with Equatable {
  final bool redirectToAccountSelection;

  const Unauthenticated({this.redirectToAccountSelection = false});

  @override
  List<Object?> get props => [redirectToAccountSelection];
}

class RestoringSession extends AuthenticationState {
  const RestoringSession();
}

class VerifyingIdentity extends AuthenticationState {
  final String userId;
  const VerifyingIdentity({required this.userId});
}

class Authenticating extends AuthenticationState {
  const Authenticating();
}

class LoggingOutState extends AuthenticationState {
  const LoggingOutState();
}

class Authenticated extends AuthenticationState with Equatable {
  final String localUserId;

  const Authenticated({required this.localUserId});

  @override
  List<Object?> get props => [localUserId];
}

class SwitchingAccounts extends AuthenticationState {
  const SwitchingAccounts();
}

class ConnectionFailure extends AuthenticationState {
  final String serverUrl;

  ConnectionFailure({required this.serverUrl});
}

class AuthenticationError extends AuthenticationState with Equatable {
  final dynamic error;
  final String serverUrl;
  final ClientCertificate? clientCertificate;
  final List<HeaderEntry>? additionalHeaders;
  final String? username;

  const AuthenticationError({
    this.error,
    required this.serverUrl,
    this.clientCertificate,
    this.additionalHeaders,
    this.username,
  });

  @override
  List<Object?> get props => [error, serverUrl, clientCertificate, username];
}
