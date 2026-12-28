package com.alpharedge.engine;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.document.TradeTransaction.TradeType;
import com.alpharedge.dto.tax.SimulateTradeRequest;
import com.alpharedge.dto.tax.SimulationResult;
import com.alpharedge.dto.tax.TaxSummary;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class TaxEngineServiceTest {

    private final TaxEngineService engine = new TaxEngineService(null);

    private static TradeTransaction trade(String symbol, TradeType type, int qty, String price, String date) {
        LocalDate d = LocalDate.parse(date);
        return TradeTransaction.builder()
                .id(symbol + type + date)
                .userId("u")
                .symbol(symbol)
                .type(type)
                .quantity(BigDecimal.valueOf(qty))
                .pricePerUnit(new BigDecimal(price))
                .timestamp(d.atTime(11, 0))
                .financialYear(TradeTransaction.computeFinancialYear(d.atStartOfDay()))
                .build();
    }

    private static TradeTransaction buy(String s, int q, String p, String d) { return trade(s, TradeType.BUY, q, p, d); }
    private static TradeTransaction sell(String s, int q, String p, String d) { return trade(s, TradeType.SELL, q, p, d); }

    private static void assertMoney(String expected, BigDecimal actual) {
        assertEquals(0, new BigDecimal(expected).compareTo(actual), () -> "expected " + expected + " but was " + actual);
    }

    @Test
    void shortTermGainIsTaxedAt20PercentPlusCess() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("INFY", 10, "100", "2025-05-01"),
                sell("INFY", 10, "150", "2025-09-01")));
        assertMoney("500", s.getShortTermGain());
        assertMoney("100", s.getShortTermTax());
        assertMoney("4", s.getCess());
        assertMoney("104", s.getTotalTax());
        assertFalse(s.getMatchedLots().get(0).isLongTerm());
    }

    @Test
    void longTermGainUnderTheExemptionIsTaxFree() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("TCS", 100, "3000", "2024-01-10"),
                sell("TCS", 100, "4000", "2025-06-01")));
        assertMoney("100000", s.getLongTermGain());
        assertMoney("100000", s.getLtcgExemptionUsed());
        assertMoney("0", s.getTotalTax());
    }

    @Test
    void longTermGainAboveTheExemptionIsTaxedAt12Point5Percent() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("TCS", 100, "2000", "2024-01-10"),
                sell("TCS", 100, "4000", "2025-06-01")));
        assertMoney("200000", s.getLongTermGain());
        assertMoney("75000", s.getTaxableLongTermGain());
        assertMoney("9375", s.getLongTermTax());
        assertMoney("9750", s.getTotalTax());
    }

    @Test
    void shortTermLossIsSetOffAgainstLongTermGain() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("TCS", 100, "2000", "2024-01-10"),
                sell("TCS", 100, "4000", "2025-06-01"),   // LTCG 2,00,000
                buy("WIPRO", 100, "500", "2025-05-01"),
                sell("WIPRO", 100, "200", "2025-08-01"))); // STCL 30,000
        assertMoney("30000", s.getShortTermLoss());
        assertMoney("170000", s.getNetLongTermGain());
        assertMoney("45000", s.getTaxableLongTermGain());
        assertMoney("5850", s.getTotalTax());
        assertMoney("0", s.getShortTermLossCarriedForward());
    }

    @Test
    void longTermLossCannotReduceShortTermGain() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("ITC", 100, "400", "2024-01-10"),
                sell("ITC", 100, "350", "2025-06-01"),    // LTCL 5,000
                buy("SBIN", 100, "700", "2025-05-01"),
                sell("SBIN", 100, "800", "2025-08-01"))); // STCG 10,000
        assertMoney("10000", s.getNetShortTermGain());
        assertMoney("2080", s.getTotalTax());
        assertMoney("5000", s.getLongTermLossCarriedForward());
    }

    @Test
    void exactlyTwelveMonthsIsStillShortTerm() {
        assertFalse(EquityTaxRules.isLongTerm(LocalDate.of(2024, 6, 1), LocalDate.of(2025, 6, 1)));
        assertTrue(EquityTaxRules.isLongTerm(LocalDate.of(2024, 6, 1), LocalDate.of(2025, 6, 2)));
    }

    @Test
    void salesBefore23July2024UseTheOldRates() {
        TaxSummary s = engine.calculate("u", "2024-25", List.of(
                buy("HDFCBANK", 10, "1000", "2024-04-05"),
                sell("HDFCBANK", 10, "1100", "2024-06-01")));
        assertMoney("15", s.getMatchedLots().get(0).getRatePercent());
        assertMoney("150", s.getShortTermTax());
    }

    @Test
    void fifoUsesBuysFromEarlierYearsAndEarlierSellsConsumeLots() {
        List<TradeTransaction> trades = List.of(
                buy("RELIANCE", 10, "1000", "2023-05-01"),
                buy("RELIANCE", 10, "2000", "2024-05-01"),
                sell("RELIANCE", 10, "2500", "2024-09-01"),   // FY 2024-25 uses the 2023 lot
                sell("RELIANCE", 10, "2500", "2025-06-01"));  // FY 2025-26 uses the 2024 lot
        TaxSummary s = engine.calculate("u", "2025-26", trades);
        assertEquals(1, s.getMatchedLots().size());
        TaxSummary.MatchedLot lot = s.getMatchedLots().get(0);
        assertEquals(LocalDate.of(2024, 5, 1), lot.getBuyDate());
        assertMoney("5000", lot.getGain());
        assertTrue(lot.isLongTerm());
    }

    @Test
    void sellWithoutABuyIsLeftOutWithAWarning() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(sell("ONGC", 5, "250", "2025-07-01")));
        assertMoney("0", s.getTotalTax());
        assertTrue(s.getWarnings().stream().anyMatch(w -> w.contains("no matching buy")));
    }

    @Test
    void sameDayTradesAreFlaggedAsIntraday() {
        TaxSummary s = engine.calculate("u", "2025-26", List.of(
                buy("TATASTEEL", 50, "150", "2025-07-01"),
                sell("TATASTEEL", 50, "152", "2025-07-01")));
        assertTrue(s.getWarnings().stream().anyMatch(w -> w.contains("intraday")));
    }

    @Test
    void rejectsMalformedFinancialYear() {
        assertThrows(IllegalArgumentException.class, () -> engine.calculate("u", "2025-27", List.of()));
        assertThrows(IllegalArgumentException.class, () -> engine.calculate("u", "FY25", List.of()));
    }

    @Test
    void simulationShowsTheSavingFromWaitingUntilLongTerm() {
        engine.setClock(Clock.fixed(LocalDate.of(2025, 12, 27).atTime(12, 0)
                .atZone(ZoneId.of("Asia/Kolkata")).toInstant(), ZoneId.of("Asia/Kolkata")));
        List<TradeTransaction> trades = new ArrayList<>(List.of(buy("ICICIBANK", 100, "1000", "2025-04-10")));
        SimulateTradeRequest req = new SimulateTradeRequest("ICICIBANK", BigDecimal.valueOf(100), new BigDecimal("1100"));

        SimulationResult r = engine.simulate("u", req, trades);

        assertMoney("10000", r.getGain());
        assertMoney("10000", r.getShortTermPart());
        assertMoney("2080", r.getTaxIfSoldToday());
        assertEquals(LocalDate.of(2026, 4, 11), r.getLongTermFrom());
        assertEquals(105L, r.getDaysUntilLongTerm());
        assertMoney("0", r.getTaxIfSoldLongTerm());
        assertMoney("2080", r.getTaxSavedByWaiting());
    }

    @Test
    void simulationWarnsWhenSellingMoreThanHeld() {
        engine.setClock(Clock.fixed(LocalDate.of(2025, 12, 27).atTime(12, 0)
                .atZone(ZoneId.of("Asia/Kolkata")).toInstant(), ZoneId.of("Asia/Kolkata")));
        SimulationResult r = engine.simulate("u",
                new SimulateTradeRequest("INFY", BigDecimal.valueOf(20), new BigDecimal("1500")),
                List.of(buy("INFY", 5, "1400", "2025-05-01")));
        assertFalse(r.getWarnings().isEmpty());
        assertMoney("5", r.getMatchedLots().get(0).getQuantity());
    }

    @Test
    void moneyUsesIndianGroupingAndPutsTheSignFirst() {
        assertEquals("₹1,25,000.00", TaxEngineService.money(new BigDecimal("125000")));
        assertEquals("-₹1,800.00", TaxEngineService.money(new BigDecimal("-1800")));
        assertEquals("₹999.50", TaxEngineService.money(new BigDecimal("999.5")));
        assertEquals("₹1,23,45,678.00", TaxEngineService.money(new BigDecimal("12345678")));
    }
}
