/// ORCA Financing - Shared Data Models
///
/// Pure data classes representing API responses and domain entities.
/// Each model includes a `fromMap` factory and a `toMap` method.
/// No business logic lives here.
library orca_frontend.shared.models;

import 'package:orca_frontend/core/utils/helpers.dart';

/// A registered user (customer or admin).
class User {
  final String? id;
  final String? userId;
  final String? fullName;
  final String? username;
  final String? phone;
  final String? email;
  final String? role;
  final String? avatarUrl;
  final String? identityType;
  final String? identityNumberMasked;

  User({
    this.id,
    this.userId,
    this.fullName,
    this.username,
    this.phone,
    this.email,
    this.role,
    this.avatarUrl,
    this.identityType,
    this.identityNumberMasked,
  });

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id']?.toString(),
      userId: map['user_id']?.toString(),
      fullName: map['full_name']?.toString(),
      username: map['username']?.toString(),
      phone: map['phone']?.toString(),
      email: map['email']?.toString(),
      role: map['role']?.toString(),
      avatarUrl: map['avatar_url']?.toString(),
      identityType: map['identity_type']?.toString(),
      identityNumberMasked: map['identity_number_masked']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (fullName != null) 'full_name': fullName,
      if (username != null) 'username': username,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (role != null) 'role': role,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (identityType != null) 'identity_type': identityType,
      if (identityNumberMasked != null)
        'identity_number_masked': identityNumberMasked,
    };
  }

  /// Returns true if the user has an admin or super_admin role.
  bool get isAdmin => role == 'admin' || role == 'super_admin';
}

/// A registered device (PC) linked to a customer.
class Device {
  final String? id;
  final String? deviceId;
  final String? pcId;
  final String? publicCode;
  final String? deviceLabel;
  final String? platform;
  final String? status;
  final String? customerPhone;
  final String? customerId;
  final String? userId;

  Device({
    this.id,
    this.deviceId,
    this.pcId,
    this.publicCode,
    this.deviceLabel,
    this.platform,
    this.status,
    this.customerPhone,
    this.customerId,
    this.userId,
  });

  factory Device.fromMap(Map<String, dynamic> map) {
    return Device(
      id: map['id']?.toString(),
      deviceId: map['device_id']?.toString(),
      pcId: map['pc_id']?.toString(),
      publicCode: map['public_code']?.toString(),
      deviceLabel: map['device_label']?.toString(),
      platform: map['platform']?.toString(),
      status: map['status']?.toString(),
      customerPhone:
          map['customer_phone']?.toString() ?? map['phone']?.toString(),
      customerId: map['customer_id']?.toString(),
      userId: map['user_id']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (pcId != null) 'pc_id': pcId,
      if (publicCode != null) 'public_code': publicCode,
      if (deviceLabel != null) 'device_label': deviceLabel,
      if (platform != null) 'platform': platform,
      if (status != null) 'status': status,
      if (customerPhone != null) 'customer_phone': customerPhone,
      if (customerId != null) 'customer_id': customerId,
      if (userId != null) 'user_id': userId,
    };
  }

  /// Returns true if the device status is 'active'.
  bool get isActive => status?.toLowerCase() == 'active';
}

/// A loan (financing agreement) linked to a customer.
class Loan {
  final String? id;
  final String? status;
  final double? balanceAmount;
  final double? installmentAmount;
  final double? principalAmount;
  final double? depositAmount;

  Loan({
    this.id,
    this.status,
    this.balanceAmount,
    this.installmentAmount,
    this.principalAmount,
    this.depositAmount,
  });

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: map['id']?.toString(),
      status: map['status']?.toString(),
      balanceAmount: asNum(map['balance_amount']),
      installmentAmount: asNum(map['installment_amount']),
      principalAmount: asNum(map['principal_amount']),
      depositAmount: asNum(map['deposit_amount']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (status != null) 'status': status,
      if (balanceAmount != null) 'balance_amount': balanceAmount,
      if (installmentAmount != null) 'installment_amount': installmentAmount,
      if (principalAmount != null) 'principal_amount': principalAmount,
      if (depositAmount != null) 'deposit_amount': depositAmount,
    };
  }

  /// Returns true if the loan status is 'active'.
  bool get isActive => status?.toLowerCase() == 'active';
}

/// A payment record / transaction.
class Payment {
  final String? id;
  final double? amount;
  final String? reference;
  final String? status;
  final String? createdAt;
  final String? phone;
  final String? fullName;

  Payment({
    this.id,
    this.amount,
    this.reference,
    this.status,
    this.createdAt,
    this.phone,
    this.fullName,
  });

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id']?.toString(),
      amount: asNum(map['amount']),
      reference: map['reference']?.toString(),
      status: map['status']?.toString(),
      createdAt: map['created_at']?.toString(),
      phone: map['phone']?.toString(),
      fullName: map['full_name']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (reference != null) 'reference': reference,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (phone != null) 'phone': phone,
      if (fullName != null) 'full_name': fullName,
    };
  }
}

/// Admin dashboard summary statistics.
class AdminSummary {
  final int users;
  final int devices;
  final int loans;
  final double outstanding;
  final double confirmedPayments;

  AdminSummary({
    required this.users,
    required this.devices,
    required this.loans,
    required this.outstanding,
    required this.confirmedPayments,
  });

  factory AdminSummary.fromMap(Map<String, dynamic> map) {
    return AdminSummary(
      users: asNum(map['users']).toInt(),
      devices: asNum(map['devices']).toInt(),
      loans: asNum(map['loans']).toInt(),
      outstanding: asNum(map['outstanding']),
      confirmedPayments: asNum(map['confirmed_payments']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'users': users,
      'devices': devices,
      'loans': loans,
      'outstanding': outstanding,
      'confirmed_payments': confirmedPayments,
    };
  }
}

/// Identity document (NIDA / Voter ID) for a user.
class IdentityDocument {
  final String? identityType;
  final String? identityNumber;
  final String? identityNumberMasked;

  IdentityDocument({
    this.identityType,
    this.identityNumber,
    this.identityNumberMasked,
  });

  factory IdentityDocument.fromMap(Map<String, dynamic> map) {
    return IdentityDocument(
      identityType: map['identity_type']?.toString(),
      identityNumber: map['identity_number']?.toString(),
      identityNumberMasked: map['identity_number_masked']?.toString(),
    );
  }

  /// Returns 'NIDA' if type is 'nida', otherwise 'Voter ID'.
  String get typeLabel {
    return identityType == 'nida' ? 'NIDA' : 'Voter ID';
  }

  Map<String, dynamic> toMap() {
    return {
      if (identityType != null) 'identity_type': identityType,
      if (identityNumber != null) 'identity_number': identityNumber,
      if (identityNumberMasked != null)
        'identity_number_masked': identityNumberMasked,
    };
  }
}

/// Result of registering a PC (device + loan + customer).
class PcRegistrationResult {
  final Map<String, dynamic> device;
  final Map<String, dynamic> loan;
  final Map<String, dynamic> customer;

  PcRegistrationResult({
    required this.device,
    required this.loan,
    required this.customer,
  });

  factory PcRegistrationResult.fromMap(Map<String, dynamic> map) {
    return PcRegistrationResult(
      device: toMap(map['device']),
      loan: toMap(map['loan']),
      customer: toMap(map['customer']),
    );
  }
}

/// Result of a payment request.
class PaymentRequestResult {
  final String? reference;
  final String? status;
  final String? redirectUrl;

  PaymentRequestResult({
    this.reference,
    this.status,
    this.redirectUrl,
  });

  factory PaymentRequestResult.fromMap(Map<String, dynamic> map) {
    return PaymentRequestResult(
      reference: map['reference']?.toString(),
      status: map['status']?.toString(),
      redirectUrl: map['redirect_url']?.toString(),
    );
  }
}

/// Latest verified status for a Pesapal payment.
class PaymentStatusResult {
  final String reference;
  final String status;
  final String? providerStatus;

  const PaymentStatusResult({
    required this.reference,
    required this.status,
    this.providerStatus,
  });

  factory PaymentStatusResult.fromMap(Map<String, dynamic> map) {
    return PaymentStatusResult(
      reference: map['reference']?.toString() ?? '',
      status: map['status']?.toString() ?? 'unknown',
      providerStatus: map['provider_status']?.toString(),
    );
  }
}
