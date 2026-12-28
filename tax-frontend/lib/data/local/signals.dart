import 'dart:math' as math;

import '../models/stock_models.dart';

/// Technical indicators and the BUY / HOLD / SELL signal, the same rules the backend used.
class Signals {
  Signals._();

  static double rsi(List<double> p, int period) {
    if (p.length < period + 1) return 0;
    var gains = 0.0, losses = 0.0;
    for (var i = 1; i < p.length; i++) {
      final c = p[i] - p[i - 1];
      if (c > 0) gains += c;
      if (c < 0) losses += -c;
    }
    final avgGain = gains / period, avgLoss = losses / period;
    if (avgLoss == 0) return 100;
    return 100 - 100 / (1 + avgGain / avgLoss);
  }

  static double ema(List<double> p, int period) {
    if (p.isEmpty || p.length < period) return 0;
    final k = 2 / (period + 1);
    var e = p.take(period).reduce((a, b) => a + b) / period;
    for (var i = period; i < p.length; i++) {
      e = (p[i] - e) * k + e;
    }
    return e;
  }

  /// (macd line, signal line)
  static (double, double) macd(List<double> p) {
    if (p.length < 26) return (0, 0);
    final line = ema(p, 12) - ema(p, 26);
    final series = <double>[];
    for (var i = 25; i < p.length; i++) {
      final sub = p.sublist(0, i + 1);
      series.add(ema(sub, 12) - ema(sub, 26));
    }
    return (line, ema(series, 9));
  }

  static double sma(List<double> p, int period) {
    if (p.length < period) return 0;
    return p.skip(p.length - period).reduce((a, b) => a + b) / period;
  }

  /// (upper, middle, lower)
  static (double, double, double) bollinger(List<double> p) {
    if (p.length < 20) return (0, 0, 0);
    final mid = sma(p, 20);
    final last = p.skip(p.length - 20);
    final variance = last.map((x) => (x - mid) * (x - mid)).reduce((a, b) => a + b) / 20;
    final sd = math.sqrt(variance);
    return (mid + 2 * sd, mid, mid - 2 * sd);
  }

  static double volatility(List<double> p) {
    if (p.length < 2) return 0;
    final look = math.min(30, p.length);
    final last = p.sublist(p.length - look);
    final returns = <double>[];
    for (var i = 1; i < last.length; i++) {
      if (last[i - 1] != 0) returns.add((last[i] - last[i - 1]) / last[i - 1]);
    }
    if (returns.isEmpty) return 0;
    final mean = returns.reduce((a, b) => a + b) / returns.length;
    final variance = returns.map((r) => (r - mean) * (r - mean)).reduce((a, b) => a + b) / returns.length;
    return math.min(math.sqrt(variance) * 1000, 100);
  }

  static double momentum(double d1, double w1, double m1) =>
      math.max(-100, math.min(100, d1 * 0.5 + w1 * 0.3 + m1 * 0.2));

  static int risk(double vol, double price, double upper, double middle) {
    var score = 1 + vol / 100 * 6;
    final band = upper - middle;
    if (band > 0) score += math.min(math.max(0, (price - middle) / band), 1) * 3;
    return score.round().clamp(1, 10);
  }

  static StockSignal compute({
    required List<double> closes,
    required double price,
    required double change1d,
    required double change1w,
    required double change1m,
  }) {
    final r = rsi(closes, 14);
    final (m, ms) = macd(closes);
    final (upper, middle, lower) = bollinger(closes);
    final vol = volatility(closes);

    final buy = (r < 30 ? 1 : 0) + (price < lower ? 1 : 0) + (m > ms ? 1 : 0);
    final sell = (r > 70 ? 1 : 0) + (price > upper ? 1 : 0) + (m < ms ? 1 : 0);
    const strengths = {3: 'STRONG', 2: 'MODERATE', 1: 'WEAK'};
    var signal = 'HOLD', strength = 'WEAK';
    if (buy > 0) {
      signal = 'BUY';
      strength = strengths[buy]!;
    } else if (sell > 0) {
      signal = 'SELL';
      strength = strengths[sell]!;
    }

    final sb = StringBuffer();
    if (change1w > 5) {
      sb.write('Strong buying momentum over the past week (+${change1w.toStringAsFixed(1)}%). ');
    } else if (change1w > 0) {
      sb.write('Mild positive momentum over the past week (+${change1w.toStringAsFixed(1)}%). ');
    } else if (change1w < -5) {
      sb.write('Strong selling pressure over the past week (${change1w.toStringAsFixed(1)}%). ');
    } else {
      sb.write('Flat price action over the past week (${change1w.toStringAsFixed(1)}%). ');
    }
    if (r >= 70) {
      sb.write('RSI at ${r.toStringAsFixed(0)} is overbought — caution for new buys. ');
    } else if (r <= 30) {
      sb.write('RSI at ${r.toStringAsFixed(0)} is oversold — potential reversal zone. ');
    } else {
      sb.write('RSI at ${r.toStringAsFixed(0)} is neutral, not overbought. ');
    }
    sb.write(m > ms
        ? 'MACD is above signal line — bullish crossover active. '
        : 'MACD is below signal line — bearish crossover active. ');
    sb.write(vol > 60
        ? 'High volatility detected — position sizing recommended. '
        : vol > 30
            ? 'Moderate volatility. '
            : 'Low volatility environment. ');
    sb.write('Overall signal: $signal (${strength.toLowerCase()}).');

    return StockSignal(
      signal: signal,
      strength: strength,
      rsi: r,
      macd: m,
      macdSignal: ms,
      sma7: sma(closes, 7),
      sma30: sma(closes, 30),
      bollingerUpper: upper,
      bollingerLower: lower,
      momentumScore: momentum(change1d, change1w, change1m),
      riskScore: risk(vol, price, upper, middle),
      explanation: sb.toString().trim(),
    );
  }
}
