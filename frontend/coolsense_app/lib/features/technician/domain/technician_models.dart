class Technician {
  const Technician({
    required this.id,
    required this.username,
    required this.email,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String email;
  final DateTime createdAt;

  factory Technician.fromJson(Map<String, dynamic> json) {
    return Technician(
      id: json['id'] as int,
      username: json['username'] as String,
      email: json['email'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
class CreateTechnicianRequest {
  const CreateTechnicianRequest({
    required this.username,
    required this.email,
    required this.password,
    required this.confirmPassword,
  });

  final String username;
  final String email;
  final String password;
  final String confirmPassword;

  Map<String, dynamic> toJson() => {
        'username': username,
        'email': email,
        'password': password,
        'confirm_password': confirmPassword,
      };
}

class UpdateTechnicianRequest {
  const UpdateTechnicianRequest({
    this.username,
    this.email,
    this.password,
    this.confirmPassword,
  });

  final String? username;
  final String? email;
  final String? password;
  final String? confirmPassword;

  bool get isEmpty => toJson().isEmpty;

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (username != null) json['username'] = username;
    if (email != null) json['email'] = email;
    if (password != null && password!.isNotEmpty) {
      json['password'] = password;
      json['confirm_password'] = confirmPassword;
    }
    return json;
  }
}
class TechnicianValidators {
  TechnicianValidators._();

  static final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_]{3,50}$');
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _hasUpper = RegExp(r'[A-Z]');
  static final RegExp _hasLower = RegExp(r'[a-z]');
  static final RegExp _hasDigit = RegExp(r'[0-9]');
  static final RegExp _hasSpecial = RegExp(r'[^A-Za-z0-9]');

  static String? username(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Username is required';
    if (!_usernamePattern.hasMatch(v)) {
      return '3–50 chars, letters/numbers/underscores only';
    }
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  /// [required] is false in edit mode when the technician isn't
  /// changing their password — an empty value is valid there.
  static String? password(String? value, {bool required = true}) {
    final v = value ?? '';
    if (v.isEmpty) return required ? 'Password is required' : null;
    if (v.length < 8 || v.length > 100) return 'Must be 8–100 characters';
    if (!_hasUpper.hasMatch(v) ||
        !_hasLower.hasMatch(v) ||
        !_hasDigit.hasMatch(v) ||
        !_hasSpecial.hasMatch(v)) {
      return 'Must include upper, lower, number, and special character';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final v = value ?? '';
    if (password.isEmpty && v.isEmpty) return null;
    if (v != password) return 'Passwords do not match';
    return null;
  }
}