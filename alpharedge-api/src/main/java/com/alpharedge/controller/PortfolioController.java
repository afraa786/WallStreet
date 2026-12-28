package com.alpharedge.controller;

import com.alpharedge.dto.request.AddHoldingRequest;
import com.alpharedge.dto.request.CreatePortfolioRequest;
import com.alpharedge.dto.response.PortfolioDTO;
import com.alpharedge.dto.response.PortfolioHistoryDTO;
import com.alpharedge.dto.response.PortfolioSummaryDTO;
import com.alpharedge.service.PortfolioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/portfolios")
@RequiredArgsConstructor
@Tag(name = "Portfolios", description = "Holdings, value, profit and loss")
public class PortfolioController {

    private final PortfolioService portfolioService;

    @PostMapping
    @Operation(summary = "Create portfolio")
    public ResponseEntity<PortfolioDTO> create(@RequestHeader("X-User-Id") String userId,
                                               @Valid @RequestBody CreatePortfolioRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(portfolioService.createPortfolio(userId, request));
    }

    @GetMapping
    @Operation(summary = "List portfolios")
    public List<PortfolioDTO> list(@RequestHeader("X-User-Id") String userId) {
        return portfolioService.getPortfolios(userId);
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get portfolio with its holdings")
    public PortfolioDTO get(@PathVariable String id, @RequestHeader("X-User-Id") String userId) {
        return portfolioService.getPortfolio(id, userId);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete portfolio")
    public ResponseEntity<Void> delete(@PathVariable String id, @RequestHeader("X-User-Id") String userId) {
        portfolioService.deletePortfolio(id, userId);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{id}/holdings")
    @Operation(summary = "Add holding", description = "Adds shares of an NSE or BSE stock. The stock joins the watchlist automatically.")
    public PortfolioDTO addHolding(@PathVariable String id, @RequestHeader("X-User-Id") String userId,
                                   @Valid @RequestBody AddHoldingRequest request) {
        return portfolioService.addHolding(id, userId, request);
    }

    @DeleteMapping("/{id}/holdings/{holdingId}")
    @Operation(summary = "Remove holding")
    public PortfolioDTO removeHolding(@PathVariable String id, @PathVariable String holdingId,
                                      @RequestHeader("X-User-Id") String userId) {
        return portfolioService.removeHolding(id, holdingId, userId);
    }

    @GetMapping("/{id}/summary")
    @Operation(summary = "Portfolio summary", description = "Value, invested amount, P&L, today's change and allocation, in INR")
    public PortfolioSummaryDTO summary(@PathVariable String id, @RequestHeader("X-User-Id") String userId) {
        return portfolioService.getSummary(id, userId);
    }

    @GetMapping("/{id}/history")
    @Operation(summary = "Value history", description = "Portfolio value at each day's close, for charts")
    public PortfolioHistoryDTO history(@PathVariable String id, @RequestHeader("X-User-Id") String userId,
                                       @RequestParam(defaultValue = "30") int days) {
        return portfolioService.getHistory(id, userId, days);
    }
}
