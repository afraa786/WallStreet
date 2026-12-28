package com.alpharedge.document;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.LocalDateTime;

/** A stock on the watchlist. Prices and signals are refreshed for every active one. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@Document(collection = "tracked_stocks")
public class TrackedStock {

    @Id
    private String id;

    /** Yahoo symbol, e.g. RELIANCE.NS or 500325.BO */
    @Indexed(unique = true)
    private String stockId;

    /** Ticker without the exchange suffix, e.g. RELIANCE */
    private String symbol;

    private String name;

    /** NSE or BSE */
    private String exchange;

    @Builder.Default
    private Boolean isActive = true;

    @Builder.Default
    private LocalDateTime createdAt = LocalDateTime.now();
}
