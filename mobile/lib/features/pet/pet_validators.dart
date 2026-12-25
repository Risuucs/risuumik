/// Dihitung per karakter (rune), sama dengan `length()` Postgres.
String? validatePetName(String? value) {
  final length = (value ?? '').trim().runes.length;
  if (length < 1 || length > 20) return 'Nama pet wajib 1-20 karakter.';
  return null;
}
