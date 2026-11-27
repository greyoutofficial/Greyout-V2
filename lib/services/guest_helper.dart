import 'package:shared_preferences/shared_preferences.dart';

/// Mirrors: com.greyout.app.Helper.GuestHelper
/// Utility class for managing guest mode.
/// Guest users can browse the feed but cannot interact with other features.
class GuestHelper {
  static const String _prefsKey = 'isGuest';

  /// Check if the current user is logged in as a guest
  static Future<bool> isGuest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? false;
  }

  /// Set guest mode flag
  static Future<void> setGuestMode(bool isGuest) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, isGuest);
  }

  /// Clear guest mode (used when the user signs up for real)
  static Future<void> clearGuestMode() async {
    await setGuestMode(false);
  }
}
