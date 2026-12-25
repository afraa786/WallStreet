import 'package:alpharedge_flutter/data/models/trade_model.dart';
import 'package:alpharedge_flutter/services/api_client.dart';

const _userId = 'user-1';
const _header = {'X-User-Id': _userId};

class TradeRepository {
  final ApiClient apiClient;
  TradeRepository(this.apiClient);

  Future<List<TradeModel>> fetchTrades({String? fy}) async {
    final data = await apiClient.get<List<dynamic>>(
      '/trades',
      queryParameters: fy != null ? {'fy': fy} : null,
      headers: _header,
    );
    return data
        .map((e) => TradeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TradeModel> addTrade({
    required String coinSymbol,
    required String type,
    required double quantity,
    required double pricePerUnit,
    required DateTime timestamp,
    required String exchangeName,
    String? notes,
  }) async {
    final data = await apiClient.post<Map<String, dynamic>>(
      '/trades',
      data: {
        'userId': _userId,
        'entityType': 'INDIVIDUAL',
        'coinSymbol': coinSymbol.toUpperCase(),
        'type': type,
        'quantity': quantity,
        'pricePerUnit': pricePerUnit,
        'timestamp': timestamp.toIso8601String(),
        'exchangeName': exchangeName,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      headers: _header,
    );
    return TradeModel.fromJson(data);
  }

  Future<void> deleteTrade(String tradeId) async {
    await apiClient.delete<void>('/trades/$tradeId', headers: _header);
  }
}
