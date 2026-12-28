package com.alpharedge.scheduler;

import com.alpharedge.service.AlertService;
import com.alpharedge.service.StockService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Refreshes watchlist prices while NSE and BSE are open (Monday to Friday,
 * 9:15 am to 3:30 pm IST) and checks price alerts after each refresh.
 * Exchange holidays are not skipped; on those days the price simply does not change.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class MarketScheduler {

    private final StockService stockService;
    private final AlertService alertService;

    /** Every 5 minutes during market hours, plus one run just after the close. */
    @Scheduled(cron = "0 */5 9-15 * * MON-FRI", zone = "Asia/Kolkata")
    @Scheduled(cron = "0 35 15 * * MON-FRI", zone = "Asia/Kolkata")
    public void refreshPrices() {
        run(false);
    }

    /** Signals use daily closes, so hourly is plenty. */
    @Scheduled(cron = "0 20 10-15 * * MON-FRI", zone = "Asia/Kolkata")
    @Scheduled(cron = "0 45 15 * * MON-FRI", zone = "Asia/Kolkata")
    public void refreshSignals() {
        run(true);
    }

    private void run(boolean withSignals) {
        try {
            stockService.refreshWatchlist(withSignals);
            alertService.checkAndTriggerAlerts();
        } catch (Exception ex) {
            log.error("Scheduled market refresh failed", ex);
        }
    }
}
