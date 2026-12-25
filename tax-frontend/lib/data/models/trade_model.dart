class TradeModel {
  final String id;
  final String coinSymbol;
  final String type; // BUY | SELL
  final double quantity;
  final double pricePerUnit;
  final double totalAmount;
  final double tdsPaid;
  final String exchangeName;
  final String financialYear;
  final String? notes;
  final DateTime timestamp;

  TradeModel({
    required this.id,
    required this.coinSymbol,
    required this.type,
    required this.quantity,
    required this.pricePerUnit,
    required this.totalAmount,
    required this.tdsPaid,
    required this.exchangeName,
    required this.financialYear,
    this.notes,
    required this.timestamp,
  });

  bool get isBuy => type == 'BUY';

  factory TradeModel.fromJson(Map<String, dynamic> json) => TradeModel(
        id: (json['id'] ?? '') as String,
        coinSymbol: (json['coinSymbol'] ?? '') as String,
        type: (json['type'] ?? 'BUY') as String,
        quantity: ((json['quantity'] ?? 0) as num).toDouble(),
        pricePerUnit: ((json['pricePerUnit'] ?? 0) as num).toDouble(),
        totalAmount: ((json['totalAmount'] ?? 0) as num).toDouble(),
        tdsPaid: ((json['tdsPaid'] ?? 0) as num).toDouble(),
        exchangeName: (json['exchangeName'] ?? '') as String,
        financialYear: (json['financialYear'] ?? '') as String,
        notes: json['notes'] as String?,
        timestamp: DateTime.tryParse((json['timestamp'] ?? '') as String) ??
            DateTime.now(),
      );
}
