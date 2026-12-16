import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (e) {
      debugPrint('⚠️ Failed to load .env: $e');
    }
  }

  static const String supportBaleUrl = 'https://ble.ir/poortak_support';
  static const String supportTelegramUrl = 'https://t.me/poortak_support';
  static const String supportWhatsappUrl = 'https://wa.me/989112869976';

  /// Value of one points unit in Toman. Hardcoded for now; the backend will
  /// expose it via API later, at which point only this source changes.
  static const int defaultPointValueToman = 1000;

  static int get pointValueToman {
    final raw =
        dotenv.env['POINT_VALUE_TOMAN']?.trim().replaceAll('"', '') ?? '';
    final parsed = int.tryParse(raw);
    return parsed != null && parsed > 0 ? parsed : defaultPointValueToman;
  }

  /// Gates sending `allowFreePurchase` on the CafeBazaar quote. Off by default
  /// so the free-purchase flow ships dark until the backend is verified.
  static bool get allowFreePurchaseEnabled {
    final raw = dotenv.env['ALLOW_FREE_PURCHASE']?.trim().replaceAll('"', '') ??
        '';
    return raw.toLowerCase() == 'true';
  }

  static String get cafeBazaarRsaKey {
    final value = dotenv.env['CAFEBAZAAR_RSA_KEY']?.trim() ?? '';
    if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
      return value.substring(1, value.length - 1);
    }
    return value;
  }
}
