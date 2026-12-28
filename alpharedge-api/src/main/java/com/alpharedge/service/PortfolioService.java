package com.alpharedge.service;

import com.alpharedge.document.Holding;
import com.alpharedge.document.Portfolio;
import com.alpharedge.document.PriceSnapshot;
import com.alpharedge.document.TrackedStock;
import com.alpharedge.dto.request.AddHoldingRequest;
import com.alpharedge.dto.request.CreatePortfolioRequest;
import com.alpharedge.dto.response.PortfolioDTO;
import com.alpharedge.dto.response.PortfolioHistoryDTO;
import com.alpharedge.dto.response.PortfolioSummaryDTO;
import com.alpharedge.dto.response.PortfolioSummaryDTO.HoldingPerformanceDTO;
import com.alpharedge.engine.EquityTaxRules;
import com.alpharedge.exception.PortfolioNotFoundException;
import com.alpharedge.mapper.StockMapper;
import com.alpharedge.market.ChartData;
import com.alpharedge.market.YahooFinanceClient;
import com.alpharedge.repository.PortfolioRepository;
import com.alpharedge.repository.PriceSnapshotRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class PortfolioService {

    private static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);

    private final PortfolioRepository portfolioRepo;
    private final PriceSnapshotRepository snapshotRepo;
    private final StockService stockService;
    private final YahooFinanceClient yahoo;
    private final StockMapper mapper;

    public PortfolioDTO createPortfolio(String userId, CreatePortfolioRequest request) {
        Portfolio p = Portfolio.builder().userId(userId).name(request.getName().trim()).holdings(new ArrayList<>()).build();
        return mapper.toDTO(portfolioRepo.save(p));
    }

    public List<PortfolioDTO> getPortfolios(String userId) {
        return portfolioRepo.findByUserId(userId).stream().map(mapper::toDTO).toList();
    }

    public PortfolioDTO getPortfolio(String portfolioId, String userId) {
        return mapper.toDTO(find(portfolioId, userId));
    }

    public void deletePortfolio(String portfolioId, String userId) {
        portfolioRepo.delete(find(portfolioId, userId));
    }

    /** Adds shares. The stock is put on the watchlist if it is not there yet, so its price is kept up to date. */
    public PortfolioDTO addHolding(String portfolioId, String userId, AddHoldingRequest request) {
        Portfolio portfolio = find(portfolioId, userId);
        TrackedStock stock = stockService.requireTracked(request.getStockId());
        portfolio.getHoldings().add(Holding.builder()
                .stockId(stock.getStockId())
                .stockName(stock.getName())
                .symbol(stock.getSymbol())
                .quantity(request.getQuantity())
                .buyPrice(request.getBuyPrice())
                .buyDate(request.getBuyDate())
                .notes(request.getNotes())
                .build());
        return mapper.toDTO(portfolioRepo.save(portfolio));
    }

    public PortfolioDTO removeHolding(String portfolioId, String holdingId, String userId) {
        Portfolio portfolio = find(portfolioId, userId);
        boolean removed = portfolio.getHoldings().removeIf(h -> h.getHoldingId().equals(holdingId));
        if (!removed) throw new PortfolioNotFoundException("Holding not found: " + holdingId);
        return mapper.toDTO(portfolioRepo.save(portfolio));
    }

    public PortfolioSummaryDTO getSummary(String portfolioId, String userId) {
        Portfolio portfolio = find(portfolioId, userId);
        LocalDate today = LocalDate.now(IST);

        BigDecimal totalValue = BigDecimal.ZERO;
        BigDecimal totalInvested = BigDecimal.ZERO;
        BigDecimal totalPrevValue = BigDecimal.ZERO;
        List<HoldingPerformanceDTO> rows = new ArrayList<>();

        for (Holding h : portfolio.getHoldings()) {
            PriceSnapshot snap = snapshotRepo.findTopByStockIdOrderByFetchedAtDesc(h.getStockId()).orElse(null);
            BigDecimal qty = h.getQuantity();
            BigDecimal invested = qty.multiply(h.getBuyPrice());
            BigDecimal price = snap != null ? snap.getPrice() : h.getBuyPrice();
            BigDecimal prevClose = snap != null && snap.getPreviousClose() != null ? snap.getPreviousClose() : price;
            BigDecimal value = qty.multiply(price);
            BigDecimal pnl = value.subtract(invested);
            BigDecimal dayChange = qty.multiply(price.subtract(prevClose));

            totalValue = totalValue.add(value);
            totalInvested = totalInvested.add(invested);
            totalPrevValue = totalPrevValue.add(qty.multiply(prevClose));

            rows.add(HoldingPerformanceDTO.builder()
                    .holdingId(h.getHoldingId())
                    .stockId(h.getStockId())
                    .symbol(h.getSymbol())
                    .stockName(h.getStockName())
                    .quantity(qty)
                    .buyPrice(h.getBuyPrice())
                    .buyDate(h.getBuyDate())
                    .currentPrice(price)
                    .currentValue(round(value))
                    .invested(round(invested))
                    .pnl(round(pnl))
                    .pnlPercent(percent(pnl, invested))
                    .dayChange(round(dayChange))
                    .dayChangePercent(percent(price.subtract(prevClose), prevClose))
                    .longTerm(h.getBuyDate() != null && EquityTaxRules.isLongTerm(h.getBuyDate(), today))
                    .build());
        }

        BigDecimal finalTotal = totalValue;
        rows.forEach(r -> r.setAllocationPercent(percent(r.getCurrentValue(), finalTotal)));
        rows.sort(Comparator.comparing(HoldingPerformanceDTO::getCurrentValue).reversed());

        Optional<HoldingPerformanceDTO> best = rows.stream().max(Comparator.comparing(HoldingPerformanceDTO::getPnlPercent));
        Optional<HoldingPerformanceDTO> worst = rows.stream().min(Comparator.comparing(HoldingPerformanceDTO::getPnlPercent));
        BigDecimal totalPnl = totalValue.subtract(totalInvested);
        BigDecimal dayChange = totalValue.subtract(totalPrevValue);

        return PortfolioSummaryDTO.builder()
                .portfolioId(portfolio.getId())
                .portfolioName(portfolio.getName())
                .totalValue(round(totalValue))
                .totalInvested(round(totalInvested))
                .totalPnl(round(totalPnl))
                .totalPnlPercent(percent(totalPnl, totalInvested))
                .dayChange(round(dayChange))
                .dayChangePercent(percent(dayChange, totalPrevValue))
                .bestPerformer(best.map(HoldingPerformanceDTO::getSymbol).orElse(null))
                .bestPerformerGain(best.map(HoldingPerformanceDTO::getPnlPercent).orElse(BigDecimal.ZERO))
                .worstPerformer(worst.map(HoldingPerformanceDTO::getSymbol).orElse(null))
                .worstPerformerLoss(worst.map(HoldingPerformanceDTO::getPnlPercent).orElse(BigDecimal.ZERO))
                .holdings(rows)
                .build();
    }

    /** Value at each day's close, for the last {@code days} calendar days. Holdings count from their buy date. */
    public PortfolioHistoryDTO getHistory(String portfolioId, String userId, int days) {
        Portfolio portfolio = find(portfolioId, userId);
        int span = Math.max(7, Math.min(days, 730));
        String range = span <= 30 ? "1mo" : span <= 90 ? "3mo" : span <= 180 ? "6mo" : span <= 365 ? "1y" : "2y";

        List<String> ids = portfolio.getHoldings().stream().map(Holding::getStockId).distinct().toList();
        Map<String, ChartData> charts = ids.isEmpty() ? Map.of() : yahoo.fetchCharts(ids, range, "1d");

        // stockId -> (date -> close)
        Map<String, NavigableMap<LocalDate, BigDecimal>> closes = new HashMap<>();
        charts.forEach((id, chart) -> {
            NavigableMap<LocalDate, BigDecimal> byDay = new TreeMap<>();
            chart.candles().forEach(c -> byDay.put(
                    Instant.ofEpochMilli(c.timestamp()).atZone(IST).toLocalDate(), BigDecimal.valueOf(c.close())));
            closes.put(id, byDay);
        });

        LocalDate today = LocalDate.now(IST);
        List<PortfolioHistoryDTO.DailyValueDTO> history = new ArrayList<>();
        for (int i = span - 1; i >= 0; i--) {
            LocalDate day = today.minusDays(i);
            BigDecimal total = BigDecimal.ZERO;
            for (Holding h : portfolio.getHoldings()) {
                if (h.getBuyDate() != null && h.getBuyDate().isAfter(day)) continue;
                NavigableMap<LocalDate, BigDecimal> byDay = closes.get(h.getStockId());
                Map.Entry<LocalDate, BigDecimal> close = byDay == null ? null : byDay.floorEntry(day);
                BigDecimal price = close != null ? close.getValue() : h.getBuyPrice();
                total = total.add(h.getQuantity().multiply(price));
            }
            history.add(new PortfolioHistoryDTO.DailyValueDTO(day, round(total)));
        }
        return PortfolioHistoryDTO.builder()
                .portfolioId(portfolio.getId())
                .portfolioName(portfolio.getName())
                .history(history)
                .build();
    }

    private Portfolio find(String portfolioId, String userId) {
        return portfolioRepo.findByIdAndUserId(portfolioId, userId)
                .orElseThrow(() -> new PortfolioNotFoundException("Portfolio not found: " + portfolioId));
    }

    private static BigDecimal round(BigDecimal v) {
        return v.setScale(2, RoundingMode.HALF_UP);
    }

    private static BigDecimal percent(BigDecimal part, BigDecimal whole) {
        if (whole == null || whole.signum() == 0) return BigDecimal.ZERO.setScale(2);
        return part.multiply(HUNDRED).divide(whole, 2, RoundingMode.HALF_UP);
    }
}
