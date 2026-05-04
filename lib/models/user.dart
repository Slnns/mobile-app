class User {
  int? id;
  String name;
  String email;
  String password;
  String role; // например: 'admin', 'user'

  User({
    this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });
}