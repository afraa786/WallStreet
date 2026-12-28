package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

/** A market index such as NIFTY 50 or SENSEX. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class IndexDTO {
    private String symbol;
    private String name;
    private BigDecimal value;
    private BigDecimal change;
    private BigDecimal changePercent;
    private BigDecimal dayHigh;
    private BigDecimal dayLow;
}
