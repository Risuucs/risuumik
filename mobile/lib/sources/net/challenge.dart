import 'source_http.dart';

const _markers = [
  'just a moment...',
  'cf_chl_opt',
  'cf-chl-',
  'cf-turnstile',
  'g-recaptcha',
  'h-captcha',
  'attention required! | cloudflare',
];

/// Halaman verifikasi bot atau CAPTCHA. Hanya dideteksi, tidak pernah dilewati.
bool isChallenge(SourceResponse response) {
  if (response.status != 403 && response.status != 503) return false;
  if (response.header('cf-mitigated') != null) return true;
  final body = response.body;
  final start =
      (body.length > 20000 ? body.substring(0, 20000) : body).toLowerCase();
  return _markers.any(start.contains);
}
