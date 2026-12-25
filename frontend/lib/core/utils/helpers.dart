/// ORCA Financing - Shared Utility Helpers
///
/// Pure helper functions used across data, domain, and presentation layers.
library orca_frontend.core.utils.helpers;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';

/// Converts a [value] to [Map<String, dynamic>]. Returns an empty map
/// if the value cannot be converted.
Map<String, dynamic> toMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return {};
}

/// Converts [value] to [List]. Returns an empty list if not a list.
List<dynamic> toList(dynamic value) {
  return value is List ? value : [];
}

/// Converts [value] to a [double]. Returns 0 on failure.
double asNum(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

/// Formats a numeric [value] as a TZS money string with thousand separators.
///
/// Example: `1234567` -> `TZS 1,234,567`
String money(dynamic value) {
  final amount = asNum(value);
  return 'TZS ${amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]},',
      )}';
}

/// Strips the `Exception: ` prefix from an error message for display.
String readableError(dynamic error) {
  return error.toString().replaceFirst('Exception: ', '');
}

/// Formats an ISO date string into `dd/MM/yyyy`. Returns `'-'` if null
/// or unparseable.
String formatDate(dynamic value) {
  if (value == null) return '-';
  try {
    final date = DateTime.parse(value.toString()).toLocal();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  } catch (_) {
    return value.toString();
  }
}

/// Shows a snackbar message using [orcaCard] as the background.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: const Color(0xFF191F27),
    ),
  );
}
