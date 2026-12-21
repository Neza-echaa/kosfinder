/// Memformat angka bulat menjadi teks Rupiah dengan pemisah titik ribuan.
///
/// Contoh: `750000` -> `Rp750.000`.
String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write('.');
    }
  }

  final prefix = isNegative ? '-Rp' : 'Rp';
  return '$prefix$buffer';
}

/// Memformat harga sewa bulanan, contoh: `Rp750.000/bulan`.
String formatMonthlyPrice(int amount) => '${formatRupiah(amount)}/bulan';
