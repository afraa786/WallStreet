import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app has no sign-in yet: every request is made as this user.
const kUserId = 'user-1';
const kUserHeader = {'X-User-Id': kUserId};

/// Email that price alerts are sent to, saved on the device.
final alertEmailProvider = StateNotifierProvider<AlertEmailNotifier, String>(
  (ref) => AlertEmailNotifier(),
);

class AlertEmailNotifier extends StateNotifier<String> {
  AlertEmailNotifier() : super('') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('alertEmail') ?? '';
  }

  Future<void> update(String email) async {
    state = email.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alertEmail', state);
  }
}
