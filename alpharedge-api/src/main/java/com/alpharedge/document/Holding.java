package com.alpharedge.document;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

/** Shares of one stock held in a portfolio. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Holding {

    @Builder.Default
    private String holdingId = UUID.randomUUID().toString();

    private String stockId;
    private String stockName;
    private String symbol;
    private BigDecimal quantity;
    /** Average buy price per share, INR */
    private BigDecimal buyPrice;
    private LocalDate buyDate;
    private String notes;

    @Builder.Default
    private LocalDateTime createdAt = LocalDateTime.now();
}
