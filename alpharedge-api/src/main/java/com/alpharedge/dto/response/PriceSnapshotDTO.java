package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** A quote. All prices INR. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PriceSnapshotDTO {
    private String id;
    private String stockId;
    private BigDecimal price;
    private BigDecimal previousClose;
    private BigDecimal change;
    private BigDecimal changePercent;
    private BigDecimal change1wPercent;
    private BigDecimal change1mPercent;
    private BigDecimal dayHigh;
    private BigDecimal dayLow;
    private Long volume;
    private BigDecimal week52High;
    private BigDecimal week52Low;
    private LocalDateTime fetchedAt;
}
