/// Helper pemformatan nominal mata uang Rupiah tanpa dependensi eksternal.
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Memformat angka menjadi string Rupiah, contoh:
  /// - `0` -> `'Rp 0'`
  /// - `150000` -> `'Rp 150.000'`
  /// - `1250000.0` -> `'Rp 1.250.000'`
  static String formatRupiah(num amount) {
    final isNegative = amount < 0;
    final rounded = amount.abs().round();
    final digits = rounded.toString();

    final buffer = StringBuffer();
    final length = digits.length;
    for (var i = 0; i < length; i++) {
      buffer.write(digits[i]);
      final remaining = length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    final prefix = isNegative ? '-Rp ' : 'Rp ';
    return '$prefix$buffer';
  }
}
