/// Central configuration for the PayTrack app.
///
/// QUICK SETUP:
/// - Android Emulator  → keep baseUrl as-is (10.0.2.2 maps to host loopback)
/// - Physical Device   → change baseUrl to your machine's LAN IP, e.g.
///                       'http://192.168.1.5:8000'
///                       (or run: adb reverse tcp:8000 tcp:8000 and keep as-is)
/// - iOS Simulator     → use 'http://localhost:8000'
class AppConfig {
  AppConfig._();

  /// Base URL of the smart_merchant FastAPI backend.
  static const String baseUrl = 'http://10.0.2.2:8000';

  /// Default merchant ID — matches the backend DEFAULT_MERCHANT_ID env var.
  static const String merchantId = 'merchant_1';

  /// When true (default), the app runs 100% offline without requiring any
  /// internet connection or backend servers. All data is saved and processed locally.
  static const bool offlineMode = true;

  /// Number of days for the Insights screen trend window.
  static const int insightsDays = 7;
}

