package com.alpharedge.market;

import com.alpharedge.exception.MarketDataException;
import com.alpharedge.exception.RateLimitException;
import com.alpharedge.exception.StockNotFoundException;
import com.fasterxml.jackson.databind.JsonNode;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Component;
import org.springframework.web.reactive.function.client.WebClient;
import org.springframework.web.reactive.function.client.WebClientResponseException;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;
import reactor.util.retry.Retry;

import java.math.BigDecimal;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * NSE and BSE market data from Yahoo Finance's public chart and search endpoints.
 * No API key is needed. These endpoints are unofficial, so every call is guarded:
 * server errors are retried twice, a 404 means the symbol does not exist, and
 * a 429 is reported as a rate limit.
 */
@Slf4j
@Component
public class YahooFinanceClient {

    private static final Duration TIMEOUT = Duration.ofSeconds(10);
    private static final Set<String> INDIAN_EXCHANGES = Set.of("NSI", "BSE");
    private static final Set<String> LISTED_TYPES = Set.of("EQUITY", "ETF");

    private final WebClient webClient;

    public YahooFinanceClient(@Qualifier("yahooFinanceWebClient") WebClient webClient) {
        this.webClient = webClient;
    }

    /**
     * @param stockId  Yahoo symbol, e.g. RELIANCE.NS or ^NSEI
     * @param range    1d, 5d, 1mo, 3mo, 6mo, 1y, 2y, 5y, max
     * @param interval 1d, 1wk or 1mo (daily or longer, so the previous close can be read from the candles)
     */
    public ChartData fetchChart(String stockId, String range, String interval) {
        return chartRequest(stockId, range, interval).block(TIMEOUT.multipliedBy(3));
    }

    /** Fetches several charts in parallel. Symbols that fail are logged and left out. */
    public Map<String, ChartData> fetchCharts(List<String> stockIds, String range, String interval) {
        Map<String, ChartData> out = new LinkedHashMap<>();
        Flux.fromIterable(stockIds)
                .flatMap(id -> chartRequest(id, range, interval)
                        .onErrorResume(ex -> {
                            log.warn("Skipping {}: {}", id, ex.getMessage());
                            return Mono.empty();
                        }), 8)
                .collectList()
                .blockOptional(TIMEOUT.multipliedBy(4))
                .orElse(List.of())
                .forEach(c -> out.put(c.stockId(), c));
        // keep the caller's order
        Map<String, ChartData> ordered = new LinkedHashMap<>();
        for (String id : stockIds) {
            ChartData c = out.get(StockSymbols.normalise(id));
            if (c != null) ordered.put(c.stockId(), c);
        }
        return ordered;
    }

    /** Search NSE and BSE listings by name or ticker. */
    public List<SearchHit> search(String query) {
        try {
            JsonNode root = webClient.get()
                    .uri(u -> u.path("/v1/finance/search")
                            .queryParam("q", query)
                            .queryParam("quotesCount", 15)
                            .queryParam("newsCount", 0)
                            .build())
                    .retrieve()
                    .bodyToMono(JsonNode.class)
                    .timeout(TIMEOUT)
                    .block();
            List<SearchHit> hits = new ArrayList<>();
            if (root == null) return hits;
            for (JsonNode q : root.path("quotes")) {
                String exchange = q.path("exchange").asText("");
                String type = q.path("quoteType").asText("");
                if (!INDIAN_EXCHANGES.contains(exchange) || !LISTED_TYPES.contains(type)) continue;
                String symbol = q.path("symbol").asText("");
                String name = text(q, "longname", text(q, "shortname", symbol));
                hits.add(new SearchHit(symbol, StockSymbols.ticker(symbol), name, StockSymbols.exchange(symbol)));
            }
            return hits;
        } catch (WebClientResponseException ex) {
            throw translate(ex, query);
        } catch (Exception ex) {
            throw new MarketDataException("Stock search failed: " + ex.getMessage(), ex);
        }
    }

    public record SearchHit(String stockId, String symbol, String name, String exchange) {}

    // ── internals ────────────────────────────────────────────────────────────

    private Mono<ChartData> chartRequest(String rawId, String range, String interval) {
        String stockId = StockSymbols.normalise(rawId);
        return webClient.get()
                .uri(u -> u.path("/v8/finance/chart/{symbol}")
                        .queryParam("range", range)
                        .queryParam("interval", interval)
                        .build(stockId))
                .retrieve()
                .bodyToMono(JsonNode.class)
                .timeout(TIMEOUT)
                .retryWhen(Retry.backoff(2, Duration.ofMillis(600))
                        .filter(ex -> ex instanceof WebClientResponseException w && w.getStatusCode().is5xxServerError())
                        .onRetryExhaustedThrow((spec, signal) -> signal.failure()))
                .map(root -> parseChart(stockId, root))
                .onErrorMap(WebClientResponseException.class, ex -> translate(ex, stockId))
                .onErrorMap(ex -> !(ex instanceof StockNotFoundException
                                || ex instanceof RateLimitException
                                || ex instanceof MarketDataException),
                        ex -> new MarketDataException("Market data unavailable for " + stockId + ": " + ex.getMessage(), ex));
    }

    private ChartData parseChart(String stockId, JsonNode root) {
        JsonNode result = root.path("chart").path("result");
        if (!result.isArray() || result.isEmpty()) {
            throw new StockNotFoundException("No market data for " + stockId);
        }
        JsonNode r = result.get(0);
        JsonNode meta = r.path("meta");

        List<ChartData.Candle> candles = new ArrayList<>();
        JsonNode ts = r.path("timestamp");
        JsonNode quote = r.path("indicators").path("quote").path(0);
        for (int i = 0; i < ts.size(); i++) {
            JsonNode close = quote.path("close").path(i);
            if (close.isMissingNode() || close.isNull()) continue; // Yahoo pads gaps with nulls
            double c = round2(close.asDouble());
            candles.add(new ChartData.Candle(
                    ts.get(i).asLong() * 1000,
                    num(quote.path("open").path(i), c),
                    num(quote.path("high").path(i), c),
                    num(quote.path("low").path(i), c),
                    c,
                    quote.path("volume").path(i).asLong(0)));
        }

        BigDecimal price = decimal(meta.path("regularMarketPrice"));
        if (price == null && !candles.isEmpty()) price = BigDecimal.valueOf(candles.get(candles.size() - 1).close());
        if (price == null) throw new StockNotFoundException("No price for " + stockId);

        // The last daily candle is the latest session, so the one before it is the previous close.
        BigDecimal previousClose = candles.size() >= 2
                ? BigDecimal.valueOf(candles.get(candles.size() - 2).close())
                : firstNonNull(decimal(meta.path("previousClose")), decimal(meta.path("chartPreviousClose")));

        String symbol = meta.path("symbol").asText(stockId);
        return new ChartData(
                symbol,
                text(meta, "longName", text(meta, "shortName", StockSymbols.ticker(symbol))),
                StockSymbols.exchange(symbol),
                meta.path("currency").asText("INR"),
                price,
                previousClose,
                decimal(meta.path("regularMarketDayHigh")),
                decimal(meta.path("regularMarketDayLow")),
                meta.path("regularMarketVolume").isNumber() ? meta.path("regularMarketVolume").asLong() : null,
                decimal(meta.path("fiftyTwoWeekHigh")),
                decimal(meta.path("fiftyTwoWeekLow")),
                candles);
    }

    private RuntimeException translate(WebClientResponseException ex, String what) {
        int status = ex.getStatusCode().value();
        if (status == 404) return new StockNotFoundException("Stock not found: " + what);
        if (status == 429) return new RateLimitException("Market data rate limit reached, try again in a minute");
        return new MarketDataException("Market data request failed (" + status + ") for " + what, ex);
    }

    private static String text(JsonNode node, String field, String fallback) {
        JsonNode v = node.path(field);
        return v.isTextual() && !v.asText().isBlank() ? v.asText() : fallback;
    }

    private static double num(JsonNode node, double fallback) {
        return node.isNumber() ? round2(node.asDouble()) : fallback;
    }

    private static BigDecimal decimal(JsonNode node) {
        return node.isNumber() ? BigDecimal.valueOf(round2(node.asDouble())) : null;
    }

    /** Yahoo sends float noise such as 2474.89990234375; prices on NSE and BSE have at most two decimals. */
    private static double round2(double v) {
        return Math.round(v * 100.0) / 100.0;
    }

    private static BigDecimal firstNonNull(BigDecimal a, BigDecimal b) {
        return a != null ? a : b;
    }
}
