package com.alpharedge.controller;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.dto.request.CreateTradeRequest;
import com.alpharedge.service.TradeService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/trades")
@RequiredArgsConstructor
@Tag(name = "Trades", description = "Buys and sells of shares, used for capital gains tax")
public class TradeController {

    private final TradeService tradeService;

    @PostMapping
    @Operation(summary = "Log a trade", description = "A delivery buy or sell of shares")
    public ResponseEntity<TradeTransaction> add(@RequestHeader("X-User-Id") String userId,
                                                @Valid @RequestBody CreateTradeRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tradeService.addTrade(userId, request));
    }

    @GetMapping
    @Operation(summary = "List trades", description = "Newest first. Optional financial year filter.")
    public List<TradeTransaction> list(@RequestHeader("X-User-Id") String userId,
                                       @Parameter(example = "2025-26") @RequestParam(required = false) String fy) {
        return tradeService.getTrades(userId, fy);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete trade")
    public ResponseEntity<Void> delete(@PathVariable String id, @RequestHeader("X-User-Id") String userId) {
        tradeService.deleteTrade(id, userId);
        return ResponseEntity.noContent().build();
    }
}
