package com.alpharedge.document;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** A delivery buy or sell of listed shares, used for capital gains tax. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@Document(collection = "stock_trades")
public class TradeTransaction {

    @Id
    private String id;

    @Indexed
    private String userId;

    /** Ticker without exchange suffix, e.g. RELIANCE. The same company bought on NSE and sold on BSE is one holding. */
    private String symbol;

    private TradeType type;
    private BigDecimal quantity;
    /** INR per share */
    private BigDecimal pricePerUnit;
    private BigDecimal totalAmount;
    private LocalDateTime timestamp;
    private String financialYear;
    private String broker;
    private String notes;

    @Builder.Default
    private LocalDateTime createdAt = LocalDateTime.now();

    public enum TradeType { BUY, SELL }

    /**
     * Indian financial year: April to March.
     * April 2025 -> "2025-26", January 2026 -> "2025-26"
     */
    public static String computeFinancialYear(LocalDateTime timestamp) {
        int year = timestamp.getYear();
        int month = timestamp.getMonthValue();
        if (month >= 4) {
            return String.format("%d-%02d", year, (year + 1) % 100);
        }
        return String.format("%d-%02d", year - 1, year % 100);
    }
}
