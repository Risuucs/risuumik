String? validateUsername(String? value) {
  final v = (value ?? '').trim();
  // Dihitung per karakter (rune), sama dengan `length()` Postgres.
  if (v.isEmpty || v.runes.length > 30) return 'Username wajib 1-30 karakter.';
  return null;
}

String? validateEmail(String? value) {
  final v = (value ?? '').trim();
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'Email tidak valid.';
  }
  return null;
}

String? validateNewPassword(String? value) {
  if ((value ?? '').length < 6) return 'Password minimal 6 karakter.';
  return null;
}

String? validateRequiredPassword(String? value) {
  if ((value ?? '').isEmpty) return 'Password wajib diisi.';
  return null;
}
