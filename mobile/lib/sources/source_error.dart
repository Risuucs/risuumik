/// Semua kegagalan sumber. `message` siap ditampilkan ke user.
sealed class SourceError implements Exception {
  const SourceError(this.message);

  final String message;

  @override
  String toString() => message;
}

class NetworkError extends SourceError {
  const NetworkError(
      [super.message = 'Tidak bisa terhubung ke sumber.', this.status]);

  /// Status HTTP bila server sempat menjawab.
  final int? status;
}

/// Situs meminta verifikasi. RisuuMik tidak melewatinya.
class ChallengeError extends SourceError {
  const ChallengeError(this.url)
      : super('Situs meminta verifikasi. Buka di browser.');

  final Uri url;
}

class ParseError extends SourceError {
  const ParseError([super.message = 'Gagal membaca data dari sumber.']);
}

class NotFoundError extends SourceError {
  const NotFoundError([super.message = 'Tidak ditemukan.']);
}

class RateLimitError extends SourceError {
  const RateLimitError(
      [super.message = 'Terlalu banyak permintaan. Coba lagi nanti.']);
}

class UnsupportedSourceError extends SourceError {
  const UnsupportedSourceError(
      [super.message = 'Sumber ini tidak mendukung fitur tersebut.']);
}
