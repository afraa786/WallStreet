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

/** A stock's quote at one moment. All prices in INR. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@Document(collection = "price_snapshots")
public class PriceSnapshot {

    @Id
    private String id;

    @Indexed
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

    @Builder.Default
    private LocalDateTime fetchedAt = LocalDateTime.now();
}
