package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CompareDTO {
    private String stockId;
    private String symbol;
    private String name;
    private BigDecimal price;
    private BigDecimal changePercent;
    private BigDecimal change1mPercent;
    private BigDecimal week52High;
    private BigDecimal week52Low;
    private BigDecimal rsi;
    private String signal;
    private BigDecimal momentumScore;
    private Integer riskScore;
}
