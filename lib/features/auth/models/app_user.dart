class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.isEmailVerified,
    this.fullName,
    this.username,
  });

  final String id;
  final String email;
  final bool isEmailVerified;
  final String? fullName;
  final String? username;
}