/// ORCA Financing - API Service
///
/// High-level API methods grouped by domain (auth, customer, admin).
/// This is the single entry point for all backend communication.
library orca_frontend.shared.services.api_service;

import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'session_service.dart';

/// High-level API service for all ORCA backend endpoints.
class ApiService {
  ApiService({
    required this.client,
    required this.session,
  });

  final ApiClient client;
  final SessionService session;

  // =========================================================================
  // AUTH
  // =========================================================================

  /// Logs in with phone and password. Persists the session on success.
  Future<void> login(String phone, String password) async {
    final response = await client.request(
      'POST',
      '/auth/login',
      body: {
        'phone': phone.trim(),
        'password': password,
      },
    );

    final token = response.data['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception(
        tr(
          'Seva haikurudisha tokeni.',
          'The server did not return a token.',
        ),
      );
    }

    final user = toMap(response.data['user']);
    await session.saveSession(token, user);
  }

  /// Registers a new customer account.
  Future<void> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    await client.request(
      'POST',
      '/auth/register',
      body: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'email': email.trim().isEmpty ? null : email.trim(),
        'password': password,
      },
    );
  }

  // =========================================================================
  // CUSTOMER
  // =========================================================================

  /// Returns the customer's registered devices.
  Future<List<Device>> getDevices() async {
    final response = await client.request('GET', '/devices');
    return (response.data as List)
        .map((e) => Device.fromMap(toMap(e)))
        .toList();
  }

  /// Returns the customer's loans.
  Future<List<Loan>> getLoans() async {
    final response = await client.request('GET', '/loans');
    return (response.data as List).map((e) => Loan.fromMap(toMap(e))).toList();
  }

  /// Returns the customer's payment history.
  Future<List<Payment>> getPayments() async {
    final response = await client.request('GET', '/payments/history');
    return (response.data as List)
        .map((e) => Payment.fromMap(toMap(e)))
        .toList();
  }

  /// Submits a payment request for a loan.
  Future<PaymentRequestResult> requestPayment(
    int loanId,
    double amount,
  ) async {
    final response = await client.request(
      'POST',
      '/payments/request',
      body: {
        'loan_id': loanId,
        'amount': amount,
      },
    );
    return PaymentRequestResult.fromMap(response.data);
  }

  /// Verifies a payment's current status with the backend and Pesapal.
  Future<PaymentStatusResult> getPaymentStatus(String reference) async {
    final response = await client.request(
      'GET',
      '/payments/${Uri.encodeComponent(reference)}/status',
    );
    return PaymentStatusResult.fromMap(response.data);
  }

  // =========================================================================
  // ADMIN
  // =========================================================================

  /// Returns the admin dashboard summary.
  Future<AdminSummary> getAdminSummary() async {
    final response = await client.request('GET', '/admin/summary');
    return AdminSummary.fromMap(response.data);
  }

  /// Returns paginated admin users.
  Future<List<User>> getAdminUsers({int limit = 10, int offset = 0}) async {
    final response = await client.request(
      'GET',
      '/admin/users?limit=$limit&offset=$offset',
    );
    final map = toMap(response.data);
    final list = toList(map['users'] ?? response.data);
    return list.map((e) => User.fromMap(toMap(e))).toList();
  }

  /// Returns admin devices.
  Future<List<Device>> getAdminDevices() async {
    final response = await client.request('GET', '/admin/devices');
    final map = toMap(response.data);
    final list = toList(map['devices'] ?? response.data);
    return list.map((e) => Device.fromMap(toMap(e))).toList();
  }

  /// Returns admin payments/transactions.
  Future<List<Payment>> getAdminPayments() async {
    final response = await client.request('GET', '/admin/payments');
    final map = toMap(response.data);
    final list = toList(
      map['payments'] ?? map['transactions'] ?? response.data,
    );
    return list.map((e) => Payment.fromMap(toMap(e))).toList();
  }

  /// Returns an identity document for a user.
  Future<IdentityDocument?> getAdminIdentityDocument(
    String userId, {
    bool reveal = false,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('A valid user ID is required.');
    }

    final query = reveal ? '?reveal=true' : '';
    final response = await client.request(
      'GET',
      '/admin/users/${Uri.encodeComponent(userId)}/identity$query',
    );
    return IdentityDocument.fromMap(response.data);
  }

  /// Sets a user's role ('admin' or 'customer').
  Future<void> setAdminUserRole(String userId, String role) async {
    if (userId.isEmpty || !['admin', 'customer'].contains(role)) {
      throw ArgumentError(
        tr(
          'Kitambulisho cha mtumiaji na jukumu sahihi vinahitajika.',
          'A valid user ID and role are required.',
        ),
      );
    }
    await client.request(
      'PATCH',
      '/admin/users/${Uri.encodeComponent(userId)}',
      body: {'role': role},
    );
  }

  /// Deletes a user.
  Future<void> deleteAdminUser(String userId) async {
    if (userId.isEmpty) {
      throw ArgumentError(
        tr('Kitambulisho cha mtumiaji kinahitajika.', 'A user ID is required.'),
      );
    }
    await client.request(
        'DELETE', '/admin/users/${Uri.encodeComponent(userId)}');
  }

  /// Deletes a device.
  Future<void> deleteAdminDevice(String deviceId) async {
    if (deviceId.isEmpty) {
      throw ArgumentError(
        tr('Kitambulisho cha kifaa kinahitajika.', 'A device ID is required.'),
      );
    }
    await client.request(
        'DELETE', '/admin/devices/${Uri.encodeComponent(deviceId)}');
  }

  /// Registers a PC and creates a loan for a customer.
  Future<PcRegistrationResult> registerPC({
    required String phone,
    required String deviceLabel,
    required String platform,
    required String identityType,
    required String identityNumber,
    required double principal,
    required double deposit,
    required double installment,
  }) async {
    final response = await client.request(
      'POST',
      '/admin/devices',
      body: {
        'phone': phone.trim(),
        'device_label': deviceLabel.trim(),
        'platform': platform,
        'identity_type': identityType,
        'identity_number': identityNumber.trim(),
        'principal_amount': principal,
        'deposit_amount': deposit,
        'installment_amount': installment,
      },
    );
    return PcRegistrationResult.fromMap(response.data);
  }
}
