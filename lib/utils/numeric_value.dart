/// Parse only finite API numbers. Callers supply the bounds of their field.
num? finiteNumber(Object? value, {num? min, num? max}) {
  final number = value is num
      ? value
      : value is String
      ? num.tryParse(value.trim())
      : null;
  if (number == null || !number.isFinite) return null;
  if (min != null && number < min) return null;
  if (max != null && number > max) return null;
  return number;
}

int? nonNegativeCount(Object? value) {
  final number = finiteNumber(value, min: 0);
  if (number == null || number % 1 != 0) return null;
  if (number is int) return number;
  final count = number.toInt();
  return count == number ? count : null;
}
