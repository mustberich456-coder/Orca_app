/// ORCA Financing - Auth Models
library orca_frontend.features.auth.models.auth_request;

class LoginRequest {
  final String phone;
  final String password;

  LoginRequest({required this.phone, required this.password});

  Map<String, dynamic> toMap() {
    return {
      'phone': phone.trim(),
      'password': password,
    };
  }
}

class RegisterRequest {
  final String fullName;
  final String phone;
  final String email;
  final String password;

  RegisterRequest({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toMap() {
    return {
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim().isEmpty ? null : email.trim(),
      'password': password,
    };
  }
}
