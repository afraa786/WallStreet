package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/** A stock on the watchlist, with its latest quote and signal when available. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TrackedStockDTO {
    private String id;
    private String stockId;
    private String symbol;
    private String name;
    private String exchange;
    private Boolean isActive;
    private LocalDateTime createdAt;
    private PriceSnapshotDTO priceSnapshot;
    private StockSignalDTO signal;
}
