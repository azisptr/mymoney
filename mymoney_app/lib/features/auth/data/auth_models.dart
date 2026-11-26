import '../../../core/utils/json_utils.dart';

/// Cerminan respons backend `user` (AuthService.toSafeUser / UsersService USER_SELECT).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.paydayDate,
    required this.currencyCode,
    required this.subscriptionTier,
  });

  final String id;
  final String fullName;
  final String email;
  final int paydayDate;
  final String currencyCode;
  final String subscriptionTier;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? fullName : parts.first;
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      paydayDate: asInt(json['paydayDate']) == 0 ? 1 : asInt(json['paydayDate']),
      currencyCode: json['currencyCode'] as String? ?? 'IDR',
      subscriptionTier: json['subscriptionTier'] as String? ?? 'FREE',
    );
  }

  AuthUser copyWith({String? fullName, int? paydayDate}) {
    return AuthUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      paydayDate: paydayDate ?? this.paydayDate,
      currencyCode: currencyCode,
      subscriptionTier: subscriptionTier,
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      user: AuthUser.fromJson(asMap(json['user'])),
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
    );
  }
}
