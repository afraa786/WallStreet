package com.alpharedge.controller;

import com.alpharedge.dto.response.*;
import com.alpharedge.service.StockService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.Arrays;
import java.util.List;

/**
 * Stocks are addressed by Yahoo symbol (RELIANCE.NS, 500325.BO) or by bare NSE ticker (RELIANCE).
 */
@Validated
@RestController
@RequestMapping("/api/v1/stocks")
@RequiredArgsConstructor
@Tag(name = "Stocks", description = "NSE and BSE stocks: search, watchlist, prices, signals and charts")
public class StockController {

    private final StockService stockService;

    @GetMapping("/search")
    @Operation(summary = "Search stocks", description = "Find NSE and BSE listings by company name or ticker")
    public List<SearchResultDTO> search(
            @Parameter(example = "tata motors") @RequestParam @NotBlank @Size(max = 60) String q) {
        return stockService.search(q);
    }

    @PostMapping("/track")
    @Operation(summary = "Add to watchlist", description = "Start tracking a stock. Its price refreshes every 5 minutes in market hours.")
    public ResponseEntity<TrackedStockDTO> track(
            @Parameter(example = "INFY") @RequestParam @NotBlank String stockId) {
        return ResponseEntity.status(HttpStatus.CREATED).body(stockService.track(stockId));
    }

    @DeleteMapping("/{stockId}")
    @Operation(summary = "Remove from watchlist")
    public ResponseEntity<Void> untrack(@PathVariable String stockId) {
        stockService.untrack(stockId);
        return ResponseEntity.noContent().build();
    }

    @GetMapping
    @Operation(summary = "Watchlist", description = "Every tracked stock with its latest quote and signal")
    public List<TrackedStockDTO> watchlist() {
        return stockService.getWatchlist();
    }

    @GetMapping("/{stockId}")
    @Operation(summary = "Stock detail", description = "Quote and signal for any NSE or BSE stock, tracked or not")
    public TrackedStockDTO detail(@PathVariable String stockId) {
        return stockService.getDetail(stockId);
    }

    @GetMapping("/{stockId}/price")
    @Operation(summary = "Live price", description = "Price and change from the previous close, in INR. Cached for 1 minute.")
    public StockPriceDTO price(@PathVariable String stockId) {
        return stockService.getPrice(stockId);
    }

    @GetMapping("/{stockId}/signal")
    @Operation(summary = "Technical signal",
            description = "RSI, MACD, moving averages and Bollinger bands from daily closes, combined into "
                    + "buy, hold or sell with a plain-English explanation and a 1 to 10 risk score.")
    public StockSignalDTO signal(@PathVariable String stockId) {
        return stockService.getSignal(stockId);
    }

    @GetMapping("/{stockId}/ohlc")
    @Operation(summary = "Candles", description = "Daily candles for 5d, 1mo, 3mo, 6mo, 1y or 2y; weekly for 5y")
    public List<OhlcDTO> ohlc(@PathVariable String stockId,
                              @RequestParam(defaultValue = "1mo") String range) {
        return stockService.getOhlc(stockId, range);
    }

    @GetMapping("/compare")
    @Operation(summary = "Compare stocks", description = "Comma-separated stocks, sorted by momentum")
    public List<CompareDTO> compare(@Parameter(example = "TCS,INFY,WIPRO") @RequestParam @NotBlank String ids) {
        List<String> list = Arrays.stream(ids.split(",")).map(String::trim).filter(s -> !s.isEmpty()).limit(10).toList();
        return stockService.compare(list);
    }
}
