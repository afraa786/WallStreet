package com.alpharedge.dto.tax;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Capital gains on listed equity shares for one financial year
 * (Section 111A short-term, Section 112A long-term). All amounts INR.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TaxSummary {

    private String userId;
    private String financialYear;

    @Schema(description = "Short-term gains before set-off (held 12 months or less)")
    private BigDecimal shortTermGain;
    @Schema(description = "Short-term losses, as a positive number")
    private BigDecimal shortTermLoss;
    @Schema(description = "Long-term gains before set-off (held more than 12 months)")
    private BigDecimal longTermGain;
    @Schema(description = "Long-term losses, as a positive number")
    private BigDecimal longTermLoss;

    @Schema(description = "Short-term gains left after losses are set off")
    private BigDecimal netShortTermGain;
    @Schema(description = "Long-term gains left after losses are set off, before the exemption")
    private BigDecimal netLongTermGain;
    @Schema(description = "Long-term exemption used this year (up to ₹1.25 lakh from FY 2024-25)")
    private BigDecimal ltcgExemptionUsed;
    private BigDecimal ltcgExemptionLimit;
    private BigDecimal taxableLongTermGain;

    private BigDecimal shortTermTax;
    private BigDecimal longTermTax;
    @Schema(description = "4% health and education cess")
    private BigDecimal cess;
    @Schema(description = "Tax payable including cess. Surcharge is not included.")
    private BigDecimal totalTax;

    @Schema(description = "Short-term loss left over, can be carried forward for 8 years if the return is filed on time")
    private BigDecimal shortTermLossCarriedForward;
    private BigDecimal longTermLossCarriedForward;

    private BigDecimal totalSellValue;
    private int sellCount;

    private List<StockTaxDetail> perStock;
    private List<MatchedLot> matchedLots;
    private List<String> warnings;
    private List<String> calculationSteps;

    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @Builder
    public static class StockTaxDetail {
        private String symbol;
        private BigDecimal sharesSold;
        private BigDecimal sellValue;
        private BigDecimal costOfShares;
        private BigDecimal shortTermGain;
        private BigDecimal longTermGain;
    }

    /** One FIFO match: part of a sell paired with part of an earlier buy. */
    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @Builder
    public static class MatchedLot {
        private String sellTradeId;
        private String symbol;
        private BigDecimal quantity;
        private LocalDate buyDate;
        private BigDecimal buyPrice;
        private LocalDate sellDate;
        private BigDecimal sellPrice;
        private long daysHeld;
        private boolean longTerm;
        private BigDecimal gain;
        @Schema(description = "Rate that applies to this gain, percent")
        private BigDecimal ratePercent;
    }
}
