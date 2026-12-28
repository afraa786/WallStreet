package com.alpharedge.market;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

/**
 * One Yahoo Finance chart response: the latest quote plus daily (or intraday) candles.
 * Prices are in the listing currency, which is INR for NSE and BSE.
 */
public record ChartData(
        String stockId,
        String name,
        String exchange,
        String currency,
        BigDecimal price,
        BigDecimal previousClose,
        BigDecimal dayHigh,
        BigDecimal dayLow,
        Long volume,
        BigDecimal week52High,
        BigDecimal week52Low,
        List<Candle> candles) {

    public record Candle(long timestamp, double open, double high, double low, double close, long volume) {}

    /** Change from the previous close, in rupees. */
    public BigDecimal change() {
        if (price == null || previousClose == null) return BigDecimal.ZERO;
        return price.subtract(previousClose).setScale(2, RoundingMode.HALF_UP);
    }

    /** Change from the previous close, in percent. */
    public BigDecimal changePercent() {
        return percentFrom(previousClose);
    }

    /** Percent change from the close {@code tradingDays} sessions ago, or null if there is not enough history. */
    public BigDecimal changePercentOver(int tradingDays) {
        if (candles == null || candles.size() <= tradingDays) return null;
        double base = candles.get(candles.size() - 1 - tradingDays).close();
        return percentFrom(BigDecimal.valueOf(base));
    }

    public List<BigDecimal> closes() {
        return candles.stream().map(c -> BigDecimal.valueOf(c.close())).toList();
    }

    private BigDecimal percentFrom(BigDecimal base) {
        if (price == null || base == null || base.signum() == 0) return BigDecimal.ZERO;
        return price.subtract(base)
                .multiply(BigDecimal.valueOf(100))
                .divide(base, 2, RoundingMode.HALF_UP);
    }
}
