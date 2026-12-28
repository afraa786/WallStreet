package com.alpharedge.service;

import com.alpharedge.config.CacheConfig;
import com.alpharedge.document.PriceSnapshot;
import com.alpharedge.dto.response.IndexDTO;
import com.alpharedge.dto.response.MarketMoversDTO;
import com.alpharedge.dto.response.MoverDTO;
import com.alpharedge.dto.response.PriceSnapshotDTO;
import com.alpharedge.mapper.StockMapper;
import com.alpharedge.market.ChartData;
import com.alpharedge.market.StockSymbols;
import com.alpharedge.market.YahooFinanceClient;
import com.alpharedge.repository.PriceSnapshotRepository;
import com.alpharedge.repository.TrackedStockRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;
import java.util.function.Function;

/** Index levels, today's movers and watchlist rankings. */
@Slf4j
@Service
@RequiredArgsConstructor
public class MarketService {

    /** Yahoo symbol -> display name */
    static final Map<String, String> INDICES = new LinkedHashMap<>();
    static {
        INDICES.put("^NSEI", "NIFTY 50");
        INDICES.put("^BSESN", "SENSEX");
        INDICES.put("^NSEBANK", "BANK NIFTY");
        INDICES.put("^CNXIT", "NIFTY IT");
    }

    /** NIFTY 50 constituents, the universe for top gainers and losers. */
    static final List<String> NIFTY_50 = List.of(
            "ADANIENT", "ADANIPORTS", "APOLLOHOSP", "ASIANPAINT", "AXISBANK", "BAJAJ-AUTO", "BAJFINANCE",
            "BAJAJFINSV", "BEL", "BHARTIARTL", "CIPLA", "COALINDIA", "DRREDDY", "EICHERMOT", "ETERNAL",
            "GRASIM", "HCLTECH", "HDFCBANK", "HDFCLIFE", "HINDALCO", "HINDUNILVR", "ICICIBANK", "INDIGO",
            "INFY", "ITC", "JIOFIN", "JSWSTEEL", "KOTAKBANK", "LT", "M&M", "MARUTI", "MAXHEALTH",
            "NESTLEIND", "NTPC", "ONGC", "POWERGRID", "RELIANCE", "SBILIFE", "SBIN", "SHRIRAMFIN",
            "SUNPHARMA", "TATACONSUM", "TMPV", "TATASTEEL", "TCS", "TECHM", "TITAN", "TRENT",
            "ULTRACEMCO", "WIPRO");

    private static final int MOVERS_PER_SIDE = 5;

    private final YahooFinanceClient yahoo;
    private final PriceSnapshotRepository snapshotRepo;
    private final TrackedStockRepository trackedRepo;
    private final StockMapper mapper;

    @Cacheable(CacheConfig.INDICES)
    public List<IndexDTO> getIndices() {
        Map<String, ChartData> charts = yahoo.fetchCharts(new ArrayList<>(INDICES.keySet()), "5d", "1d");
        return charts.values().stream()
                .map(c -> IndexDTO.builder()
                        .symbol(c.stockId())
                        .name(INDICES.getOrDefault(c.stockId(), c.name()))
                        .value(c.price())
                        .change(c.change())
                        .changePercent(c.changePercent())
                        .dayHigh(c.dayHigh())
                        .dayLow(c.dayLow())
                        .build())
                .toList();
    }

    @Cacheable(CacheConfig.MOVERS)
    public MarketMoversDTO getMovers() {
        List<String> ids = NIFTY_50.stream().map(StockSymbols::normalise).toList();
        List<MoverDTO> all = yahoo.fetchCharts(ids, "5d", "1d").values().stream()
                .map(c -> MoverDTO.builder()
                        .stockId(c.stockId())
                        .symbol(StockSymbols.ticker(c.stockId()))
                        .name(c.name())
                        .price(c.price())
                        .change(c.change())
                        .changePercent(c.changePercent())
                        .build())
                .sorted(Comparator.comparing(MoverDTO::getChangePercent).reversed())
                .toList();
        List<MoverDTO> gainers = all.stream().filter(m -> m.getChangePercent().signum() > 0)
                .limit(MOVERS_PER_SIDE).toList();
        List<MoverDTO> losers = all.reversed().stream().filter(m -> m.getChangePercent().signum() < 0)
                .limit(MOVERS_PER_SIDE).toList();
        return MarketMoversDTO.builder().gainers(gainers).losers(losers).asOf(LocalDateTime.now()).build();
    }

    /** Watchlist stocks sorted by price, changePercent, change1w, change1m or volume. */
    public Page<PriceSnapshotDTO> getRankings(String sortBy, String order, Pageable pageable) {
        List<PriceSnapshot> latest = new ArrayList<>();
        trackedRepo.findByIsActiveTrue().forEach(s ->
                snapshotRepo.findTopByStockIdOrderByFetchedAtDesc(s.getStockId()).ifPresent(latest::add));

        Comparator<PriceSnapshot> cmp = comparator(sortBy);
        if ("desc".equalsIgnoreCase(order)) cmp = cmp.reversed();
        List<PriceSnapshotDTO> sorted = latest.stream().sorted(cmp).map(mapper::toDTO).toList();

        int start = (int) Math.min(pageable.getOffset(), sorted.size());
        int end = Math.min(start + pageable.getPageSize(), sorted.size());
        return new PageImpl<>(sorted.subList(start, end), pageable, sorted.size());
    }

    private static Comparator<PriceSnapshot> comparator(String sortBy) {
        Function<PriceSnapshot, BigDecimal> key = switch (sortBy == null ? "" : sortBy.toLowerCase(Locale.ROOT)) {
            case "price" -> PriceSnapshot::getPrice;
            case "change1w" -> PriceSnapshot::getChange1wPercent;
            case "change1m" -> PriceSnapshot::getChange1mPercent;
            case "volume" -> p -> p.getVolume() == null ? null : BigDecimal.valueOf(p.getVolume());
            default -> PriceSnapshot::getChangePercent;
        };
        return Comparator.comparing(p -> Objects.requireNonNullElse(key.apply(p), BigDecimal.ZERO));
    }
}
