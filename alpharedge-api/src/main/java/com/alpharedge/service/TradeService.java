package com.alpharedge.service;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.dto.request.CreateTradeRequest;
import com.alpharedge.exception.TradeNotFoundException;
import com.alpharedge.market.StockSymbols;
import com.alpharedge.repository.TradeTransactionRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.RoundingMode;
import java.util.List;

/** Logged buys and sells of shares, the input for capital gains tax. */
@Slf4j
@Service
@RequiredArgsConstructor
public class TradeService {

    private final TradeTransactionRepository tradeRepo;

    public TradeTransaction addTrade(String userId, CreateTradeRequest req) {
        TradeTransaction trade = TradeTransaction.builder()
                .userId(userId)
                .symbol(StockSymbols.ticker(req.getSymbol()))
                .type(req.getType())
                .quantity(req.getQuantity())
                .pricePerUnit(req.getPricePerUnit())
                .totalAmount(req.getQuantity().multiply(req.getPricePerUnit()).setScale(2, RoundingMode.HALF_UP))
                .timestamp(req.getTimestamp())
                .financialYear(TradeTransaction.computeFinancialYear(req.getTimestamp()))
                .broker(blankToNull(req.getBroker()))
                .notes(blankToNull(req.getNotes()))
                .build();
        TradeTransaction saved = tradeRepo.save(trade);
        log.info("Trade saved: user={} {} {} x{}", userId, saved.getType(), saved.getSymbol(), saved.getQuantity());
        return saved;
    }

    /** Newest first. */
    public List<TradeTransaction> getTrades(String userId, String financialYear) {
        if (financialYear != null && !financialYear.isBlank()) {
            return tradeRepo.findByUserIdAndFinancialYearOrderByTimestampDesc(userId, financialYear.trim());
        }
        return tradeRepo.findByUserIdOrderByTimestampDesc(userId);
    }

    public void deleteTrade(String tradeId, String userId) {
        TradeTransaction trade = tradeRepo.findById(tradeId)
                .filter(t -> t.getUserId().equals(userId))
                .orElseThrow(() -> new TradeNotFoundException("Trade not found: " + tradeId));
        tradeRepo.delete(trade);
    }

    private static String blankToNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }
}
