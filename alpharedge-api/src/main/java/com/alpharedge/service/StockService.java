package com.alpharedge.service;

import com.alpharedge.config.CacheConfig;
import com.alpharedge.document.PriceSnapshot;
import com.alpharedge.document.StockSignal;
import com.alpharedge.document.TrackedStock;
import com.alpharedge.dto.response.*;
import com.alpharedge.engine.TechnicalAnalysisService;
import com.alpharedge.exception.StockNotFoundException;
import com.alpharedge.mapper.StockMapper;
import com.alpharedge.market.ChartData;
import com.alpharedge.market.StockSymbols;
import com.alpharedge.market.YahooFinanceClient;
import com.alpharedge.repository.PriceSnapshotRepository;
import com.alpharedge.repository.StockSignalRepository;
import com.alpharedge.repository.TrackedStockRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

/** Watchlist, quotes, signals and candles for NSE and BSE stocks. */
@Slf4j
@Service
@RequiredArgsConstructor
public class StockService {

    /** Daily candles used for signals: enough for SMA30, MACD (26 + 9) and Bollinger bands. */
    private static final String SIGNAL_RANGE = "6mo";
    private static final Set<String> CHART_RANGES = Set.of("5d", "1mo", "3mo", "6mo", "1y", "2y", "5y");

    private final YahooFinanceClient yahoo;
    private final TrackedStockRepository trackedRepo;
    private final PriceSnapshotRepository snapshotRepo;
    private final StockSignalRepository signalRepo;
    private final TechnicalAnalysisService technicalAnalysis;
    private final StockMapper mapper;

    // ── Search and watchlist ─────────────────────────────────────────────────

    @Cacheable(value = CacheConfig.SEARCH, key = "#query.trim().toLowerCase()")
    public List<SearchResultDTO> search(String query) {
        return yahoo.search(query.trim()).stream()
                .map(h -> SearchResultDTO.builder()
                        .stockId(h.stockId())
                        .symbol(h.symbol())
                        .name(h.name())
                        .exchange(h.exchange())
                        .build())
                .toList();
    }

    public TrackedStockDTO track(String rawId) {
        String stockId = StockSymbols.normalise(rawId);
        if (stockId.isEmpty() || stockId.startsWith("^")) {
            throw new StockNotFoundException("Enter an NSE or BSE stock, e.g. RELIANCE or INFY.BO");
        }
        Optional<TrackedStock> existing = trackedRepo.findByStockId(stockId);
        if (existing.isPresent() && Boolean.TRUE.equals(existing.get().getIsActive())) {
            return withLatest(existing.get());
        }

        ChartData chart = yahoo.fetchChart(stockId, SIGNAL_RANGE, "1d");
        TrackedStock stock = existing.orElseGet(TrackedStock::new);
        stock.setStockId(chart.stockId());
        stock.setSymbol(StockSymbols.ticker(chart.stockId()));
        stock.setName(chart.name());
        stock.setExchange(chart.exchange());
        stock.setIsActive(true);
        if (stock.getCreatedAt() == null) stock.setCreatedAt(LocalDateTime.now());
        stock = trackedRepo.save(stock);

        snapshotRepo.save(toSnapshot(chart));
        signalRepo.save(toSignal(chart));
        log.info("Tracking {}", stock.getStockId());
        return withLatest(stock);
    }

    public void untrack(String rawId) {
        String stockId = StockSymbols.normalise(rawId);
        TrackedStock stock = trackedRepo.findByStockId(stockId)
                .orElseThrow(() -> new StockNotFoundException("Not on watchlist: " + stockId));
        stock.setIsActive(false);
        trackedRepo.save(stock);
    }

    public List<TrackedStockDTO> getWatchlist() {
        return trackedRepo.findByIsActiveTrue().stream().map(this::withLatest).toList();
    }

    /** Ensures a stock is tracked and returns it. Used when a holding or alert names a new stock. */
    public TrackedStock requireTracked(String rawId) {
        String stockId = StockSymbols.normalise(rawId);
        return trackedRepo.findByStockId(stockId)
                .filter(s -> Boolean.TRUE.equals(s.getIsActive()))
                .orElseGet(() -> {
                    track(stockId);
                    return trackedRepo.findByStockId(stockId)
                            .orElseThrow(() -> new StockNotFoundException("Stock not found: " + stockId));
                });
    }

    // ── Detail ───────────────────────────────────────────────────────────────

    /** Detail for any NSE/BSE stock. Watchlist stocks use stored data; others are fetched live and not saved. */
    public TrackedStockDTO getDetail(String rawId) {
        String stockId = StockSymbols.normalise(rawId);
        Optional<TrackedStock> tracked = trackedRepo.findByStockId(stockId);
        if (tracked.isPresent() && Boolean.TRUE.equals(tracked.get().getIsActive())) {
            TrackedStockDTO dto = withLatest(tracked.get());
            if (dto.getPriceSnapshot() != null && dto.getSignal() != null) return dto;
        }
        ChartData chart = yahoo.fetchChart(stockId, SIGNAL_RANGE, "1d");
        return TrackedStockDTO.builder()
                .id(tracked.map(TrackedStock::getId).orElse(null))
                .stockId(chart.stockId())
                .symbol(StockSymbols.ticker(chart.stockId()))
                .name(chart.name())
                .exchange(chart.exchange())
                .isActive(tracked.map(TrackedStock::getIsActive).orElse(false))
                .createdAt(tracked.map(TrackedStock::getCreatedAt).orElse(null))
                .priceSnapshot(mapper.toDTO(toSnapshot(chart)))
                .signal(mapper.toDTO(toSignal(chart)))
                .build();
    }

    @Cacheable(value = CacheConfig.STOCK_PRICES, key = "T(com.alpharedge.market.StockSymbols).normalise(#rawId)")
    public StockPriceDTO getPrice(String rawId) {
        ChartData chart = yahoo.fetchChart(StockSymbols.normalise(rawId), "5d", "1d");
        return StockPriceDTO.builder()
                .stockId(chart.stockId())
                .symbol(StockSymbols.ticker(chart.stockId()))
                .price(chart.price())
                .previousClose(chart.previousClose())
                .change(chart.change())
                .changePercent(chart.changePercent())
                .lastUpdated(LocalDateTime.now())
                .build();
    }

    @Cacheable(value = CacheConfig.STOCK_SIGNALS, key = "T(com.alpharedge.market.StockSymbols).normalise(#rawId)")
    public StockSignalDTO getSignal(String rawId) {
        String stockId = StockSymbols.normalise(rawId);
        return signalRepo.findTopByStockIdOrderByComputedAtDesc(stockId)
                .map(mapper::toDTO)
                .orElseGet(() -> mapper.toDTO(toSignal(yahoo.fetchChart(stockId, SIGNAL_RANGE, "1d"))));
    }

    /** Candles for charts. Ranges up to 2 years are daily; 5 years is weekly. */
    @Cacheable(value = CacheConfig.OHLC, key = "T(com.alpharedge.market.StockSymbols).normalise(#rawId) + '|' + #range")
    public List<OhlcDTO> getOhlc(String rawId, String range) {
        String r = CHART_RANGES.contains(range) ? range : "1mo";
        String interval = "5y".equals(r) ? "1wk" : "1d";
        ChartData chart = yahoo.fetchChart(StockSymbols.normalise(rawId), r, interval);
        return chart.candles().stream()
                .map(c -> new OhlcDTO(c.timestamp(), c.open(), c.high(), c.low(), c.close(), c.volume()))
                .toList();
    }

    public List<CompareDTO> compare(List<String> rawIds) {
        List<String> ids = rawIds.stream().map(StockSymbols::normalise).filter(s -> !s.isEmpty()).distinct().toList();
        return yahoo.fetchCharts(ids, SIGNAL_RANGE, "1d").values().stream()
                .map(chart -> {
                    StockSignal signal = toSignal(chart);
                    return CompareDTO.builder()
                            .stockId(chart.stockId())
                            .symbol(StockSymbols.ticker(chart.stockId()))
                            .name(chart.name())
                            .price(chart.price())
                            .changePercent(chart.changePercent())
                            .change1mPercent(chart.changePercentOver(21))
                            .week52High(chart.week52High())
                            .week52Low(chart.week52Low())
                            .rsi(signal.getRsi())
                            .signal(signal.getSignal().name())
                            .momentumScore(signal.getMomentumScore())
                            .riskScore(signal.getRiskScore())
                            .build();
                })
                .sorted(Comparator.comparing(CompareDTO::getMomentumScore, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    // ── Scheduled refresh ────────────────────────────────────────────────────

    /** Saves a fresh snapshot for every watchlist stock, and new signals when {@code withSignals}. */
    public void refreshWatchlist(boolean withSignals) {
        List<String> ids = trackedRepo.findByIsActiveTrue().stream().map(TrackedStock::getStockId).toList();
        if (ids.isEmpty()) return;
        Map<String, ChartData> charts = yahoo.fetchCharts(ids, SIGNAL_RANGE, "1d");
        for (ChartData chart : charts.values()) {
            try {
                snapshotRepo.save(toSnapshot(chart));
                if (withSignals) signalRepo.save(toSignal(chart));
            } catch (Exception ex) {
                log.error("Could not save market data for {}", chart.stockId(), ex);
            }
        }
        log.info("Refreshed {} of {} watchlist stocks{}", charts.size(), ids.size(), withSignals ? " with signals" : "");
    }

    // ── Mapping ──────────────────────────────────────────────────────────────

    private TrackedStockDTO withLatest(TrackedStock stock) {
        TrackedStockDTO dto = mapper.toDTO(stock);
        snapshotRepo.findTopByStockIdOrderByFetchedAtDesc(stock.getStockId())
                .map(mapper::toDTO).ifPresent(dto::setPriceSnapshot);
        signalRepo.findTopByStockIdOrderByComputedAtDesc(stock.getStockId())
                .map(mapper::toDTO).ifPresent(dto::setSignal);
        return dto;
    }

    PriceSnapshot toSnapshot(ChartData chart) {
        return PriceSnapshot.builder()
                .stockId(chart.stockId())
                .price(chart.price())
                .previousClose(chart.previousClose())
                .change(chart.change())
                .changePercent(chart.changePercent())
                .change1wPercent(chart.changePercentOver(5))
                .change1mPercent(chart.changePercentOver(21))
                .dayHigh(chart.dayHigh())
                .dayLow(chart.dayLow())
                .volume(chart.volume())
                .week52High(chart.week52High())
                .week52Low(chart.week52Low())
                .fetchedAt(LocalDateTime.now())
                .build();
    }

    StockSignal toSignal(ChartData chart) {
        BigDecimal zero = BigDecimal.ZERO;
        TechnicalAnalysisService.StockSignalResult r = technicalAnalysis.computeAll(
                chart.closes(),
                chart.changePercent(),
                Objects.requireNonNullElse(chart.changePercentOver(5), zero),
                Objects.requireNonNullElse(chart.changePercentOver(21), zero),
                chart.price());
        return StockSignal.builder()
                .stockId(chart.stockId())
                .rsi(r.getRsi())
                .macd(r.getMacd())
                .macdSignal(r.getMacdSignal())
                .macdHistogram(r.getMacdHistogram())
                .sma7(r.getSma7())
                .sma30(r.getSma30())
                .bollingerUpper(r.getBollingerUpper())
                .bollingerMiddle(r.getBollingerMiddle())
                .bollingerLower(r.getBollingerLower())
                .signal(StockSignal.Signal.valueOf(r.getSignal()))
                .strength(StockSignal.SignalStrength.valueOf(r.getStrength()))
                .volatilityScore(r.getVolatilityScore())
                .momentumScore(r.getMomentumScore())
                .signalExplanation(r.getSignalExplanation())
                .riskScore(r.getRiskScore())
                .computedAt(LocalDateTime.now())
                .build();
    }
}
