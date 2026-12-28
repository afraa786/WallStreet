package com.alpharedge.config;

import com.github.benmanes.caffeine.cache.Caffeine;
import org.springframework.cache.CacheManager;
import org.springframework.cache.caffeine.CaffeineCacheManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;
import java.util.List;
import java.util.Map;

@Configuration
public class CacheConfig {

    public static final String STOCK_PRICES = "stockPrices";
    public static final String STOCK_SIGNALS = "stockSignals";
    public static final String INDICES = "indices";
    public static final String MOVERS = "movers";
    public static final String SEARCH = "stockSearch";
    public static final String OHLC = "ohlc";

    private static final Map<String, Duration> TTL = Map.of(
            STOCK_PRICES, Duration.ofMinutes(1),
            INDICES, Duration.ofMinutes(1),
            MOVERS, Duration.ofMinutes(5),
            OHLC, Duration.ofMinutes(5),
            STOCK_SIGNALS, Duration.ofHours(1),
            SEARCH, Duration.ofHours(6));

    @Bean
    public CacheManager cacheManager() {
        CaffeineCacheManager manager = new CaffeineCacheManager() {
            @Override
            protected com.github.benmanes.caffeine.cache.Cache<Object, Object> createNativeCaffeineCache(String name) {
                return Caffeine.newBuilder()
                        .maximumSize(500)
                        .expireAfterWrite(TTL.getOrDefault(name, Duration.ofMinutes(5)))
                        .build();
            }
        };
        manager.setCacheNames(List.of(STOCK_PRICES, STOCK_SIGNALS, INDICES, MOVERS, SEARCH, OHLC));
        return manager;
    }
}
