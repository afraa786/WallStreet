package com.alpharedge.market;

import java.util.Locale;

/**
 * Stock identifiers used across the API.
 *
 * A stock id is the Yahoo Finance symbol: "RELIANCE.NS" for NSE, "500325.BO"
 * for BSE, "^NSEI" for an index. Users may type a bare ticker ("reliance"),
 * which is taken to mean the NSE listing.
 */
public final class StockSymbols {

    public static final String NSE_SUFFIX = ".NS";
    public static final String BSE_SUFFIX = ".BO";

    private StockSymbols() {}

    /** "reliance" -> "RELIANCE.NS", "500325" -> "500325.BO", "infy.bo" -> "INFY.BO". */
    public static String normalise(String raw) {
        if (raw == null) return "";
        String s = raw.trim().toUpperCase(Locale.ROOT).replace(' ', '-');
        if (s.isEmpty()) return s;
        if (s.startsWith("^") || s.endsWith(NSE_SUFFIX) || s.endsWith(BSE_SUFFIX)) return s;
        // BSE scrip codes are six digits
        if (s.matches("\\d{6}")) return s + BSE_SUFFIX;
        return s + NSE_SUFFIX;
    }

    /** "RELIANCE.NS" -> "RELIANCE". Indices keep their caret. */
    public static String ticker(String stockId) {
        String s = normalise(stockId);
        if (s.endsWith(NSE_SUFFIX) || s.endsWith(BSE_SUFFIX)) return s.substring(0, s.length() - 3);
        return s;
    }

    /** NSE, BSE or INDEX. */
    public static String exchange(String stockId) {
        String s = normalise(stockId);
        if (s.startsWith("^")) return "INDEX";
        return s.endsWith(BSE_SUFFIX) ? "BSE" : "NSE";
    }
}
