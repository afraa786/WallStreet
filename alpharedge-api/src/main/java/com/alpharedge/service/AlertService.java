package com.alpharedge.service;

import com.alpharedge.document.PriceAlert;
import com.alpharedge.document.PriceSnapshot;
import com.alpharedge.document.TrackedStock;
import com.alpharedge.dto.request.CreateAlertRequest;
import com.alpharedge.dto.response.AlertDTO;
import com.alpharedge.exception.AlertNotFoundException;
import com.alpharedge.mapper.StockMapper;
import com.alpharedge.repository.PriceAlertRepository;
import com.alpharedge.repository.PriceSnapshotRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/** Price alerts: an email when a stock goes above or below a target. */
@Slf4j
@Service
@RequiredArgsConstructor
public class AlertService {

    private static final DateTimeFormatter WHEN = DateTimeFormatter.ofPattern("d MMM yyyy, h:mm a");

    private final PriceAlertRepository alertRepo;
    private final PriceSnapshotRepository snapshotRepo;
    private final StockService stockService;
    private final StockMapper mapper;
    private final JavaMailSender mailSender;

    public AlertDTO createAlert(String userId, CreateAlertRequest request) {
        TrackedStock stock = stockService.requireTracked(request.getStockId());
        PriceAlert alert = PriceAlert.builder()
                .userId(userId)
                .stockId(stock.getStockId())
                .stockName(stock.getName())
                .symbol(stock.getSymbol())
                .alertType(request.getAlertType())
                .targetPrice(request.getTargetPrice())
                .notifyEmail(request.getNotifyEmail().trim())
                .build();
        return mapper.toDTO(alertRepo.save(alert));
    }

    public List<AlertDTO> getUserAlerts(String userId) {
        return alertRepo.findByUserIdAndIsActiveTrue(userId).stream().map(mapper::toDTO).toList();
    }

    public void deactivateAlert(String alertId, String userId) {
        PriceAlert alert = alertRepo.findByIdAndUserId(alertId, userId)
                .orElseThrow(() -> new AlertNotFoundException("Alert not found: " + alertId));
        alert.setIsActive(false);
        alertRepo.save(alert);
    }

    /** Checks every open alert against the latest snapshot. Runs after each price refresh. */
    public void checkAndTriggerAlerts() {
        List<PriceAlert> open = alertRepo.findByIsActiveTrueAndIsTriggeredFalse();
        for (PriceAlert alert : open) {
            try {
                PriceSnapshot snap = snapshotRepo.findTopByStockIdOrderByFetchedAtDesc(alert.getStockId()).orElse(null);
                if (snap == null || snap.getPrice() == null) continue;
                boolean hit = alert.getAlertType() == PriceAlert.AlertType.PRICE_ABOVE
                        ? snap.getPrice().compareTo(alert.getTargetPrice()) >= 0
                        : snap.getPrice().compareTo(alert.getTargetPrice()) <= 0;
                if (!hit) continue;
                alert.setIsTriggered(true);
                alert.setIsActive(false);
                alert.setTriggeredAt(LocalDateTime.now());
                alertRepo.save(alert);
                sendEmail(alert, snap.getPrice());
                log.info("Alert {} triggered for {}", alert.getId(), alert.getStockId());
            } catch (Exception ex) {
                log.error("Error checking alert {}", alert.getId(), ex);
            }
        }
    }

    private void sendEmail(PriceAlert alert, BigDecimal price) {
        try {
            String direction = alert.getAlertType() == PriceAlert.AlertType.PRICE_ABOVE ? "rose above" : "fell below";
            SimpleMailMessage message = new SimpleMailMessage();
            message.setTo(alert.getNotifyEmail());
            message.setSubject("WallStreet alert: " + alert.getSymbol() + " " + direction + " ₹" + alert.getTargetPrice().toPlainString());
            message.setText(alert.getStockName() + " (" + alert.getSymbol() + ") " + direction + " your target.\n\n"
                    + "Target: ₹" + alert.getTargetPrice().toPlainString() + "\n"
                    + "Price now: ₹" + price.toPlainString() + "\n"
                    + "At: " + WHEN.format(alert.getTriggeredAt()) + " IST\n\n"
                    + "This alert is now switched off. Create a new one in the app if you want another.\n\n"
                    + "WallStreet. Not investment advice.");
            mailSender.send(message);
        } catch (Exception ex) {
            log.error("Could not send alert email for alert {}", alert.getId(), ex);
        }
    }
}
