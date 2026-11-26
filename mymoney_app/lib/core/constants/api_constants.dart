/// Konfigurasi endpoint. Ganti base URL saat build:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1`
class ApiConstants {
  ApiConstants._();

  /// 10.0.2.2 = localhost host machine dari emulator Android.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  static String get serverOrigin => baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');

  /// Ubah path relatif dari backend (mis. /uploads/receipts/x.jpg) menjadi URL absolut.
  static String absoluteUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$serverOrigin$path';
  }

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';

  // Users
  static const String me = '/users/me';

  // Master data
  static const String wallets = '/wallets';
  static const String categories = '/categories';

  // Transactions
  static const String transactions = '/transactions';
  static const String aiParse = '/transactions/ai-parse';
  static const String scanReceipt = '/transactions/scan-receipt';

  // Budgets, goals, bills, debts
  static const String budgets = '/budgets';
  static const String savingGoals = '/saving-goals';
  static const String recurringBills = '/recurring-bills';
  static const String debts = '/debts';

  // Analytics & intelligence
  static const String dashboard = '/analytics/dashboard';
  static const String cashflow = '/analytics/cashflow';
  static const String insights = '/intelligence/insights';
  static const String insightsGenerate = '/intelligence/insights/generate';
}
