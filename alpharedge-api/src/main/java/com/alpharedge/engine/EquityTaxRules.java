package com.alpharedge.engine;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Capital gains rules for listed equity shares on which STT is paid
 * (Income Tax Act sections 111A and 112A).
 *
 * <ul>
 *   <li>Held for more than 12 months: long-term. Otherwise short-term.</li>
 *   <li>Sold on or after 23 July 2024: short-term 20%, long-term 12.5%.
 *       Sold before: short-term 15%, long-term 10%.</li>
 *   <li>Long-term gains up to ₹1.25 lakh a year are exempt from FY 2024-25 (₹1 lakh before).</li>
 *   <li>A 4% health and education cess applies on the tax.</li>
 * </ul>
 * Surcharge, the Section 87A rebate and the 31 January 2018 grandfathering
 * of cost are not applied.
 */
public final class EquityTaxRules {

    /** Finance (No. 2) Act 2024 changed the rates for transfers from this date. */
    public static final LocalDate NEW_RATES_FROM = LocalDate.of(2024, 7, 23);

    /** Shares bought before this date may use the 31 Jan 2018 price as cost (grandfathering). */
    public static final LocalDate GRANDFATHERING_CUTOFF = LocalDate.of(2018, 2, 1);

    public static final BigDecimal CESS_RATE = new BigDecimal("0.04");

    private EquityTaxRules() {}

    /** Long-term when sold more than 12 months after buying. */
    public static boolean isLongTerm(LocalDate buyDate, LocalDate sellDate) {
        return sellDate.isAfter(buyDate.plusMonths(12));
    }

    /** First date on which shares bought on {@code buyDate} can be sold as long-term. */
    public static LocalDate longTermFrom(LocalDate buyDate) {
        return buyDate.plusMonths(12).plusDays(1);
    }

    /** Rate in percent for a gain realised on {@code sellDate}. */
    public static BigDecimal ratePercent(boolean longTerm, LocalDate sellDate) {
        boolean newRates = !sellDate.isBefore(NEW_RATES_FROM);
        if (longTerm) return newRates ? new BigDecimal("12.5") : new BigDecimal("10");
        return newRates ? new BigDecimal("20") : new BigDecimal("15");
    }

    /** Yearly long-term exemption for a financial year such as "2025-26". */
    public static BigDecimal ltcgExemption(String financialYear) {
        return startYear(financialYear) >= 2024 ? new BigDecimal("125000") : new BigDecimal("100000");
    }

    public static LocalDate fyStart(String financialYear) {
        return LocalDate.of(startYear(financialYear), 4, 1);
    }

    public static LocalDate fyEnd(String financialYear) {
        return LocalDate.of(startYear(financialYear) + 1, 3, 31);
    }

    /** "2025-26" -> 2025. */
    public static int startYear(String financialYear) {
        if (financialYear == null || !financialYear.matches("\\d{4}-\\d{2}")) {
            throw new IllegalArgumentException("Financial year must look like 2025-26, got: " + financialYear);
        }
        int start = Integer.parseInt(financialYear.substring(0, 4));
        int endShort = Integer.parseInt(financialYear.substring(5));
        if ((start + 1) % 100 != endShort) {
            throw new IllegalArgumentException("Financial year must be consecutive years, e.g. 2025-26, got: " + financialYear);
        }
        return start;
    }
}
