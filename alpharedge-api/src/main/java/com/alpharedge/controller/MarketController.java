package com.alpharedge.controller;

import com.alpharedge.dto.response.IndexDTO;
import com.alpharedge.dto.response.MarketMoversDTO;
import com.alpharedge.dto.response.PriceSnapshotDTO;
import com.alpharedge.service.MarketService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/market")
@RequiredArgsConstructor
@Tag(name = "Market", description = "Indices, today's movers and watchlist rankings")
public class MarketController {

    private final MarketService marketService;

    @GetMapping("/indices")
    @Operation(summary = "Indices", description = "NIFTY 50, SENSEX, BANK NIFTY and NIFTY IT with today's change")
    public List<IndexDTO> indices() {
        return marketService.getIndices();
    }

    @GetMapping("/movers")
    @Operation(summary = "Top movers", description = "Five biggest gainers and losers among NIFTY 50 stocks today")
    public MarketMoversDTO movers() {
        return marketService.getMovers();
    }

    @GetMapping("/rankings")
    @Operation(summary = "Watchlist rankings")
    public Page<PriceSnapshotDTO> rankings(
            @Parameter(description = "changePercent, price, change1w, change1m or volume")
            @RequestParam(defaultValue = "changePercent") String sortBy,
            @RequestParam(defaultValue = "desc") String order,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return marketService.getRankings(sortBy, order, PageRequest.of(Math.max(page, 0), Math.min(Math.max(size, 1), 100)));
    }
}
