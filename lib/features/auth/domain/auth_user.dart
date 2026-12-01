class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
    this.avatarUrl,
    required this.hasProfile,
  });

  final String id;
  final String email;
  final String? fullName;
  final String? avatarUrl;
  final bool hasProfile;

  String get displayName {
    final name = fullName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final atIndex = email.indexOf('@');
    return atIndex > 0 ? email.substring(0, atIndex) : 'Pengguna';
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['fullName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      hasProfile: json['hasProfile'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'fullName': fullName,
    'avatarUrl': avatarUrl,
    'hasProfile': hasProfile,
  };

  AuthUser copyWith({String? fullName, String? avatarUrl, bool? hasProfile}) {
    return AuthUser(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      hasProfile: hasProfile ?? this.hasProfile,
    );
  }
}
