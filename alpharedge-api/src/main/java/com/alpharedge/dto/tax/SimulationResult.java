package com.alpharedge.dto.tax;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@Schema(description = "Tax effect of a sale if it were made today, and if it waited until every share sold is long-term")
public class SimulationResult {

    private String symbol;
    private BigDecimal quantity;
    private BigDecimal sellPrice;
    private BigDecimal saleValue;
    @Schema(description = "Gain on this sale after FIFO cost")
    private BigDecimal gain;
    private BigDecimal shortTermPart;
    private BigDecimal longTermPart;

    @Schema(description = "Extra tax this sale adds to the year's bill, including cess")
    private BigDecimal taxIfSoldToday;
    private BigDecimal netAfterTax;
    private BigDecimal effectiveTaxRatePct;

    @Schema(description = "First date on which every share sold would be long-term. Null when they already are.")
    private LocalDate longTermFrom;
    private Long daysUntilLongTerm;
    @Schema(description = "Extra tax if the same sale is made on longTermFrom at the same price")
    private BigDecimal taxIfSoldLongTerm;
    private BigDecimal taxSavedByWaiting;

    private List<TaxSummary.MatchedLot> matchedLots;
    private List<String> warnings;
    private List<String> calculationSteps;
    private String recommendation;
}
