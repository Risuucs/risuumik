String? validateUsername(String? value) {
  final v = (value ?? '').trim();
  // Dihitung per karakter (rune), sama dengan `length()` Postgres.
  if (v.isEmpty || v.runes.length > 30) return 'Username wajib 1-30 karakter.';
  return null;
}

/// Nama di Kelola Profil; disimpan di kolom `username`.
String? validateName(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty || v.runes.length > 30) return 'Nama wajib 1-30 karakter.';
  return null;
}

/// @username (`handle`); sama dengan `0016_profil_id_urut.sql`.
String? validateHandle(String? value) {
  if (!RegExp(r'^[a-z0-9._]{3,24}$').hasMatch(value ?? '')) {
    return 'Username 3-24 karakter: huruf kecil, angka, titik, atau _.';
  }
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
