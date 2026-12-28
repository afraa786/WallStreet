import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// The user's watchlist, portfolios, alerts and trades, saved as JSON on the phone.
class LocalStore {
  static const _watchlist = 'ws.watchlist';
  static const _portfolios = 'ws.portfolios';
  static const _alerts = 'ws.alerts';
  static const _trades = 'ws.trades';

  static final _rand = Random();

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  Future<List<Map<String, dynamic>>> _read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    // The background alert check runs in another isolate and may have changed the file.
    await prefs.reload();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _write(String key, List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(list));
  }

  /// {stockId, symbol, name, exchange}
  Future<List<Map<String, dynamic>>> watchlist() => _read(_watchlist);
  Future<void> saveWatchlist(List<Map<String, dynamic>> v) => _write(_watchlist, v);

  /// {id, name, holdings: [{holdingId, stockId, symbol, stockName, quantity, buyPrice, buyDate}]}
  Future<List<Map<String, dynamic>>> portfolios() => _read(_portfolios);
  Future<void> savePortfolios(List<Map<String, dynamic>> v) => _write(_portfolios, v);

  /// {id, stockId, symbol, stockName, alertType, targetPrice, notifyEmail, createdAt}
  Future<List<Map<String, dynamic>>> alerts() => _read(_alerts);
  Future<void> saveAlerts(List<Map<String, dynamic>> v) => _write(_alerts, v);

  /// {id, symbol, type, quantity, pricePerUnit, totalAmount, timestamp, financialYear, broker, notes}
  Future<List<Map<String, dynamic>>> trades() => _read(_trades);
  Future<void> saveTrades(List<Map<String, dynamic>> v) => _write(_trades, v);
}
