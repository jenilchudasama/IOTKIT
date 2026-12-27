import 'dart:convert';

import 'package:http/http.dart' as http;

class PincodeInfo {
  const PincodeInfo({required this.city, required this.state, required this.areas});

  final String city;
  final String state;
  final List<String> areas;
}

/// Looks up an Indian PIN code (India Post public API). Returns null if the PIN is
/// unknown or the network fails, so the form stays editable by hand.
/// The PIN is sent to api.postalpincode.in; only the 6 digits are sent.
Future<PincodeInfo?> lookupPincode(String pin) async {
  if (!RegExp(r'^\d{6}$').hasMatch(pin)) return null;
  try {
    final res = await http.get(Uri.parse('https://api.postalpincode.in/pincode/$pin')).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final list = jsonDecode(res.body) as List;
    if (list.isEmpty) return null;
    final first = list.first as Map<String, dynamic>;
    if (first['Status'] != 'Success') return null;
    final offices = (first['PostOffice'] as List).cast<Map<String, dynamic>>();
    if (offices.isEmpty) return null;
    return PincodeInfo(
      city: offices.first['District'] as String? ?? '',
      state: offices.first['State'] as String? ?? '',
      areas: [for (final o in offices) o['Name'] as String? ?? ''],
    );
  } catch (_) {
    return null;
  }
}
