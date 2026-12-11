/// Authenticated user profile stored locally.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
  });

  final String name;
  final String email;

  String get initial =>
      name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';

  UserProfile copyWith({String? name, String? email}) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
    );
  }
}
