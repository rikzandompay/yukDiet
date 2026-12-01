sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AiRateLimitException extends AppException {
  const AiRateLimitException([
    super.message = 'Batas analisis AI hari ini sudah habis. Kamu masih bisa mencatat lewat Input Manual.',
  ]);
}

class AiInvalidResponseException extends AppException {
  const AiInvalidResponseException([
    super.message = 'Gagal menganalisis. Coba lagi atau gunakan Input Manual.',
  ]);
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Tidak dapat terhubung ke server. Periksa koneksi internetmu atau gunakan fitur offline.',
  ]);
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}

class AuthException extends AppException {
  const AuthException([
    super.message = 'Sesi masuk Google berakhir. Silakan masuk kembali.',
  ]);
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'Terjadi gangguan pada server. Coba beberapa saat lagi.',
  ]);
}
