import 'dart:ui';

/// Six RGB digits are opaque. Eight digits retain the existing ARGB order.
Color? parseHexColor(String? raw) {
  if (raw == null) return null;
  final match = _hexColor.firstMatch(raw.trim());
  final digits = match?.group(1);
  if (digits == null) return null;
  final value = int.tryParse(digits, radix: 16);
  if (value == null) return null;
  return Color(digits.length == 6 ? value | 0xff000000 : value);
}

final _hexColor = RegExp(r'^(?:#|0[xX])?([0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?)$');
