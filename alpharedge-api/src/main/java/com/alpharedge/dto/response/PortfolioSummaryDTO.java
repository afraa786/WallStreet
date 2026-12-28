package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/** Value, profit and loss of a portfolio at the latest prices. All amounts INR. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PortfolioSummaryDTO {
    private String portfolioId;
    private String portfolioName;
    private BigDecimal totalValue;
    private BigDecimal totalInvested;
    private BigDecimal totalPnl;
    private BigDecimal totalPnlPercent;
    /** Change since the previous close */
    private BigDecimal dayChange;
    private BigDecimal dayChangePercent;
    private String bestPerformer;
    private BigDecimal bestPerformerGain;
    private String worstPerformer;
    private BigDecimal worstPerformerLoss;
    private List<HoldingPerformanceDTO> holdings;

    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @Builder
    public static class HoldingPerformanceDTO {
        private String holdingId;
        private String stockId;
        private String symbol;
        private String stockName;
        private BigDecimal quantity;
        private BigDecimal buyPrice;
        private LocalDate buyDate;
        private BigDecimal currentPrice;
        private BigDecimal currentValue;
        private BigDecimal invested;
        private BigDecimal pnl;
        private BigDecimal pnlPercent;
        private BigDecimal dayChange;
        private BigDecimal dayChangePercent;
        /** Share of the portfolio's current value, percent */
        private BigDecimal allocationPercent;
        /** True once held for more than 12 months, so a sale would be long-term */
        private Boolean longTerm;
    }
}
