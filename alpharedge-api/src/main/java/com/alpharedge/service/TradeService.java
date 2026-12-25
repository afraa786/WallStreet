package com.alpharedge.service;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.dto.request.CreateTradeRequest;
import com.alpharedge.exception.AlertNotFoundException;
import com.alpharedge.repository.TradeTransactionRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class TradeService {

    private static final BigDecimal TDS_RATE = new BigDecimal("0.01");

    private final TradeTransactionRepository tradeRepo;

    public TradeTransaction addTrade(String userId, CreateTradeRequest req) {
        BigDecimal total = req.getQuantity()
                .multiply(req.getPricePerUnit())
                .setScale(2, RoundingMode.HALF_UP);

        // TDS 1% auto-computed on SELL for domestic exchanges
        BigDecimal tds = BigDecimal.ZERO;
        if (req.getType() == TradeTransaction.TradeType.SELL) {
            tds = total.multiply(TDS_RATE).setScale(2, RoundingMode.HALF_UP);
        }

        String fy = TradeTransaction.computeFinancialYear(req.getTimestamp());

        TradeTransaction trade = TradeTransaction.builder()
                .userId(userId)
                .entityType(req.getEntityType() != null
                        ? req.getEntityType()
                        : TradeTransaction.EntityType.INDIVIDUAL)
                .businessName(req.getBusinessName())
                .coinSymbol(req.getCoinSymbol().toUpperCase())
                .type(req.getType())
                .quantity(req.getQuantity())
                .pricePerUnit(req.getPricePerUnit())
                .totalAmount(total)
                .tdsPaid(tds)
                .timestamp(req.getTimestamp())
                .financialYear(fy)
                .exchangeName(req.getExchangeName())
                .notes(req.getNotes())
                .build();

        TradeTransaction saved = tradeRepo.save(trade);
        log.info("Trade saved: userId={} coin={} type={} qty={} price={}",
                userId, saved.getCoinSymbol(), saved.getType(),
                saved.getQuantity(), saved.getPricePerUnit());
        return saved;
    }

    public List<TradeTransaction> getTradesForUser(String userId, String financialYear) {
        if (financialYear != null && !financialYear.isBlank()) {
            return tradeRepo.findByUserIdAndFinancialYear(userId, financialYear);
        }
        return tradeRepo.findByUserId(userId);
    }

    public void deleteTrade(String tradeId, String userId) {
        TradeTransaction trade = tradeRepo.findById(tradeId)
                .filter(t -> t.getUserId().equals(userId))
                .orElseThrow(() -> new AlertNotFoundException("Trade not found: " + tradeId));
        tradeRepo.delete(trade);
        log.info("Trade deleted: {}", tradeId);
    }
}
