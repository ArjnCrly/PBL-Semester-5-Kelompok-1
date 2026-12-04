import 'package:flutter/foundation.dart';

/// Konfigurasi alamat backend Flask.
///
/// Override saat menjalankan aplikasi, misalnya untuk HP fisik:
///
/// ```bash
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
/// ```
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Base URL default sesuai platform:
  /// - Android Emulator : http://10.0.2.2:5000
  /// - Web/desktop/iOS  : http://127.0.0.1:5000
  /// - HP fisik         : wajib di-override dengan IP LAN komputer.
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://127.0.0.1:5000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://127.0.0.1:5000';
  }

  static const Duration requestTimeout = Duration(seconds: 30);

  static Uri endpoint(String path) => Uri.parse('$baseUrl$path');
}
