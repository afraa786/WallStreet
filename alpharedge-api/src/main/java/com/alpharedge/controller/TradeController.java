package com.alpharedge.controller;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.dto.request.CreateTradeRequest;
import com.alpharedge.service.TradeService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Slf4j
@RestController
@RequestMapping("/api/v1/trades")
@RequiredArgsConstructor
@Tag(name = "Trades", description = "Manual trade entry for tax calculation")
public class TradeController {

    private final TradeService tradeService;

    @PostMapping
    @Operation(summary = "Add trade", description = "Log a BUY or SELL trade. TDS auto-computed at 1% for SELL.")
    public ResponseEntity<TradeTransaction> addTrade(
            @RequestHeader("X-User-Id") String userId,
            @Valid @RequestBody CreateTradeRequest request) {
        log.info("Add trade: userId={} coin={} type={}", userId,
                request.getCoinSymbol(), request.getType());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(tradeService.addTrade(userId, request));
    }

    @GetMapping
    @Operation(summary = "Get trades", description = "List all trades for user. Optional ?fy=2025-26 filter.")
    public ResponseEntity<List<TradeTransaction>> getTrades(
            @RequestHeader("X-User-Id") String userId,
            @Parameter(description = "Financial year e.g. 2025-26")
            @RequestParam(required = false) String fy) {
        return ResponseEntity.ok(tradeService.getTradesForUser(userId, fy));
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete trade", description = "Remove a logged trade.")
    public ResponseEntity<Void> deleteTrade(
            @PathVariable String id,
            @RequestHeader("X-User-Id") String userId) {
        tradeService.deleteTrade(id, userId);
        return ResponseEntity.noContent().build();
    }
}
