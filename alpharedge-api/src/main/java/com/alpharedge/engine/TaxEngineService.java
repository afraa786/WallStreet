package com.alpharedge.engine;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.document.TradeTransaction.TradeType;
import com.alpharedge.dto.tax.SimulateTradeRequest;
import com.alpharedge.dto.tax.SimulationResult;
import com.alpharedge.dto.tax.TaxSummary;
import com.alpharedge.dto.tax.TaxSummary.MatchedLot;
import com.alpharedge.market.StockSymbols;
import com.alpharedge.repository.TradeTransactionRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.*;

/**
 * Capital gains on listed shares, matched first-in first-out per stock.
 *
 * Every trade the user has logged is replayed in date order, so shares bought
 * in earlier years are matched correctly. Only sells inside the requested
 * financial year count towards that year's tax.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TaxEngineService {

    static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final String SIMULATED_ID = "simulated-sell";
    private static final int SCALE = 2;
    private static final RoundingMode ROUND = RoundingMode.HALF_UP;
    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);
    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("d MMM yyyy");

    private final TradeTransactionRepository tradeRepo;
    private Clock clock = Clock.system(IST);

    /** For tests. */
    void setClock(Clock clock) {
        this.clock = clock;
    }

    // ── Public API ────────────────────────────────────────────────────────────

    public TaxSummary calculateForUser(String userId, String financialYear) {
        return calculate(userId, financialYear, tradeRepo.findByUserIdOrderByTimestampAsc(userId));
    }

    public SimulationResult simulate(String userId, SimulateTradeRequest req) {
        List<TradeTransaction> trades = tradeRepo.findByUserIdOrderByTimestampAsc(userId);
        return simulate(userId, req, trades);
    }

    SimulationResult simulate(String userId, SimulateTradeRequest req, List<TradeTransaction> trades) {
        String symbol = StockSymbols.ticker(req.getSymbol());
        LocalDateTime now = LocalDateTime.now(clock);
        LocalDate today = now.toLocalDate();
        BigDecimal saleValue = req.getQuantity().multiply(req.getSellPrice()).setScale(SCALE, ROUND);

        // Sell today
        Outcome todayOutcome = taxOfExtraSell(userId, trades, symbol, req, now);
        List<MatchedLot> lots = todayOutcome.lots;
        BigDecimal matchedQty = lots.stream().map(MatchedLot::getQuantity).reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal gain = sum(lots, null);
        BigDecimal stPart = sum(lots, false);
        BigDecimal ltPart = sum(lots, true);

        List<String> warnings = new ArrayList<>();
        if (matchedQty.compareTo(req.getQuantity()) < 0) {
            warnings.add(String.format("You have %s %s shares on record but are selling %s. Only %s are matched to buys; "
                            + "log the missing buy trades for an accurate figure.",
                    plain(matchedQty), symbol, plain(req.getQuantity()), plain(matchedQty)));
        }

        // Sell once every share is long-term, same price
        LocalDate longTermFrom = lots.stream()
                .filter(l -> !l.isLongTerm())
                .map(l -> EquityTaxRules.longTermFrom(l.getBuyDate()))
                .max(Comparator.naturalOrder())
                .orElse(null);
        BigDecimal taxIfWait = null;
        BigDecimal saved = null;
        Long daysToWait = null;
        if (longTermFrom != null) {
            daysToWait = ChronoUnit.DAYS.between(today, longTermFrom);
            Outcome waitOutcome = taxOfExtraSell(userId, trades, symbol, req, longTermFrom.atTime(10, 0));
            taxIfWait = waitOutcome.extraTax;
            saved = todayOutcome.extraTax.subtract(taxIfWait).setScale(SCALE, ROUND);
        }

        BigDecimal effective = saleValue.signum() == 0 ? BigDecimal.ZERO
                : todayOutcome.extraTax.multiply(HUNDRED).divide(saleValue, SCALE, ROUND);

        List<String> steps = new ArrayList<>();
        steps.add(String.format("Sell %s %s at %s = %s", plain(req.getQuantity()), symbol, money(req.getSellPrice()), money(saleValue)));
        for (MatchedLot l : lots) {
            steps.add(String.format("%s shares bought %s at %s, held %d days (%s): gain %s",
                    plain(l.getQuantity()), DAY.format(l.getBuyDate()), money(l.getBuyPrice()), l.getDaysHeld(),
                    l.isLongTerm() ? "long-term" : "short-term", money(l.getGain())));
        }
        steps.add(String.format("Short-term part %s, long-term part %s", money(stPart), money(ltPart)));
        steps.add(String.format("This year's tax goes from %s to %s, so this sale adds %s including cess",
                money(todayOutcome.before.getTotalTax()), money(todayOutcome.after.getTotalTax()), money(todayOutcome.extraTax)));
        if (longTermFrom != null) {
            steps.add(String.format("Sold on %s at the same price, it would add %s instead", DAY.format(longTermFrom), money(taxIfWait)));
        }

        return SimulationResult.builder()
                .symbol(symbol)
                .quantity(req.getQuantity())
                .sellPrice(req.getSellPrice())
                .saleValue(saleValue)
                .gain(gain)
                .shortTermPart(stPart)
                .longTermPart(ltPart)
                .taxIfSoldToday(todayOutcome.extraTax)
                .netAfterTax(saleValue.subtract(todayOutcome.extraTax).setScale(SCALE, ROUND))
                .effectiveTaxRatePct(effective)
                .longTermFrom(longTermFrom)
                .daysUntilLongTerm(daysToWait)
                .taxIfSoldLongTerm(taxIfWait)
                .taxSavedByWaiting(saved)
                .matchedLots(lots)
                .warnings(warnings)
                .calculationSteps(steps)
                .recommendation(recommend(gain, todayOutcome.extraTax, longTermFrom, daysToWait, saved))
                .build();
    }

    // ── Core calculation ──────────────────────────────────────────────────────

    public TaxSummary calculate(String userId, String financialYear, List<TradeTransaction> allTrades) {
        LocalDate fyStart = EquityTaxRules.fyStart(financialYear);
        LocalDate fyEnd = EquityTaxRules.fyEnd(financialYear);

        List<String> steps = new ArrayList<>();
        List<String> warnings = new ArrayList<>();
        steps.add("Financial year " + financialYear + " (" + DAY.format(fyStart) + " to " + DAY.format(fyEnd) + ")");

        List<TradeTransaction> trades = allTrades.stream()
                .filter(t -> t.getTimestamp() != null && !t.getTimestamp().toLocalDate().isAfter(fyEnd))
                .sorted(Comparator.comparing(TradeTransaction::getTimestamp)
                        .thenComparing(t -> t.getType() == TradeType.BUY ? 0 : 1))
                .toList();

        Map<String, Deque<Lot>> openLots = new HashMap<>();
        List<MatchedLot> matched = new ArrayList<>();
        Map<String, TaxSummary.StockTaxDetail> perStock = new LinkedHashMap<>();
        BigDecimal totalSellValue = BigDecimal.ZERO;
        int sellCount = 0;

        for (TradeTransaction t : trades) {
            String symbol = StockSymbols.ticker(t.getSymbol());
            Deque<Lot> lots = openLots.computeIfAbsent(symbol, k -> new ArrayDeque<>());
            LocalDate date = t.getTimestamp().toLocalDate();

            if (t.getType() == TradeType.BUY) {
                lots.addLast(new Lot(t.getQuantity(), t.getPricePerUnit(), date));
                continue;
            }

            boolean inYear = !date.isBefore(fyStart);
            BigDecimal toSell = t.getQuantity();
            if (inYear) {
                sellCount++;
                totalSellValue = totalSellValue.add(t.getQuantity().multiply(t.getPricePerUnit()));
            }
            while (toSell.signum() > 0 && !lots.isEmpty()) {
                Lot lot = lots.peekFirst();
                BigDecimal use = lot.qty.min(toSell);
                if (inYear) {
                    boolean longTerm = EquityTaxRules.isLongTerm(lot.date, date);
                    BigDecimal gain = use.multiply(t.getPricePerUnit().subtract(lot.price)).setScale(SCALE, ROUND);
                    matched.add(MatchedLot.builder()
                            .sellTradeId(t.getId())
                            .symbol(symbol)
                            .quantity(use)
                            .buyDate(lot.date)
                            .buyPrice(lot.price)
                            .sellDate(date)
                            .sellPrice(t.getPricePerUnit())
                            .daysHeld(ChronoUnit.DAYS.between(lot.date, date))
                            .longTerm(longTerm)
                            .gain(gain)
                            .ratePercent(EquityTaxRules.ratePercent(longTerm, date))
                            .build());
                    addToStock(perStock, symbol, use, t.getPricePerUnit(), lot.price, gain, longTerm);
                    if (lot.date.equals(date)) {
                        warnings.add(String.format("%s: %s shares bought and sold on %s. Same-day (intraday) trades are "
                                + "speculative business income, not capital gains; they are counted here as short-term.",
                                symbol, plain(use), DAY.format(date)));
                    }
                    if (longTerm && lot.date.isBefore(EquityTaxRules.GRANDFATHERING_CUTOFF)) {
                        warnings.add(String.format("%s: %s shares were bought before 1 Feb 2018. Their cost can be raised to "
                                + "the 31 Jan 2018 price (grandfathering), which this report does not do, so the gain may be overstated.",
                                symbol, plain(use)));
                    }
                }
                lot.qty = lot.qty.subtract(use);
                toSell = toSell.subtract(use);
                if (lot.qty.signum() == 0) lots.pollFirst();
            }
            if (toSell.signum() > 0 && inYear) {
                warnings.add(String.format("%s: %s shares sold on %s have no matching buy and are left out. Add the buy trade.",
                        symbol, plain(toSell), DAY.format(date)));
            }
        }

        // Split into gains and losses by rate
        TreeMap<BigDecimal, BigDecimal> stGains = new TreeMap<>(Comparator.reverseOrder());
        TreeMap<BigDecimal, BigDecimal> ltGains = new TreeMap<>(Comparator.reverseOrder());
        BigDecimal stLoss = BigDecimal.ZERO;
        BigDecimal ltLoss = BigDecimal.ZERO;
        for (MatchedLot m : matched) {
            if (m.getGain().signum() >= 0) {
                (m.isLongTerm() ? ltGains : stGains).merge(m.getRatePercent(), m.getGain(), BigDecimal::add);
            } else if (m.isLongTerm()) {
                ltLoss = ltLoss.add(m.getGain().abs());
            } else {
                stLoss = stLoss.add(m.getGain().abs());
            }
        }
        BigDecimal grossSt = total(stGains);
        BigDecimal grossLt = total(ltGains);
        steps.add(String.format("%d sells matched to buys first-in first-out, %d matches", sellCount, matched.size()));
        steps.add(String.format("Short-term: gains %s, losses %s", money(grossSt), money(stLoss)));
        steps.add(String.format("Long-term: gains %s, losses %s", money(grossLt), money(ltLoss)));

        // Set-off: long-term losses only against long-term gains;
        // short-term losses against short-term first, then long-term. Highest rate first.
        BigDecimal ltLossLeft = offset(ltLoss, ltGains);
        BigDecimal stLossLeft = offset(stLoss, stGains);
        stLossLeft = offset(stLossLeft, ltGains);
        if (ltLoss.signum() > 0 || stLoss.signum() > 0) {
            steps.add("Losses set off: long-term losses against long-term gains, short-term losses against "
                    + "short-term gains and then long-term gains");
        }
        BigDecimal netSt = total(stGains);
        BigDecimal netLt = total(ltGains);
        steps.add(String.format("After set-off: short-term %s, long-term %s", money(netSt), money(netLt)));

        // Long-term exemption
        BigDecimal limit = EquityTaxRules.ltcgExemption(financialYear);
        BigDecimal exemptionLeft = offset(limit, ltGains);
        BigDecimal exemptionUsed = limit.subtract(exemptionLeft);
        BigDecimal taxableLt = total(ltGains);
        steps.add(String.format("Long-term exemption: %s of %s used, taxable long-term %s",
                money(exemptionUsed), money(limit), money(taxableLt)));

        // Tax
        BigDecimal stTax = taxOn(stGains, steps, "Short-term");
        BigDecimal ltTax = taxOn(ltGains, steps, "Long-term");
        BigDecimal baseTax = stTax.add(ltTax);
        BigDecimal cess = baseTax.multiply(EquityTaxRules.CESS_RATE).setScale(SCALE, ROUND);
        BigDecimal totalTax = baseTax.add(cess);
        steps.add(String.format("Tax %s + 4%% cess %s = %s", money(baseTax), money(cess), money(totalTax)));
        if (stLossLeft.signum() > 0 || ltLossLeft.signum() > 0) {
            steps.add(String.format("Losses to carry forward: short-term %s, long-term %s (up to 8 years, if you file your return on time)",
                    money(stLossLeft), money(ltLossLeft)));
        }

        return TaxSummary.builder()
                .userId(userId)
                .financialYear(financialYear)
                .shortTermGain(grossSt)
                .shortTermLoss(stLoss.setScale(SCALE, ROUND))
                .longTermGain(grossLt)
                .longTermLoss(ltLoss.setScale(SCALE, ROUND))
                .netShortTermGain(netSt)
                .netLongTermGain(netLt)
                .ltcgExemptionUsed(exemptionUsed.setScale(SCALE, ROUND))
                .ltcgExemptionLimit(limit.setScale(SCALE, ROUND))
                .taxableLongTermGain(taxableLt)
                .shortTermTax(stTax)
                .longTermTax(ltTax)
                .cess(cess)
                .totalTax(totalTax)
                .shortTermLossCarriedForward(stLossLeft.setScale(SCALE, ROUND))
                .longTermLossCarriedForward(ltLossLeft.setScale(SCALE, ROUND))
                .totalSellValue(totalSellValue.setScale(SCALE, ROUND))
                .sellCount(sellCount)
                .perStock(new ArrayList<>(perStock.values()))
                .matchedLots(matched)
                .warnings(warnings)
                .calculationSteps(steps)
                .build();
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    private record Outcome(TaxSummary before, TaxSummary after, BigDecimal extraTax, List<MatchedLot> lots) {}

    private Outcome taxOfExtraSell(String userId, List<TradeTransaction> trades, String symbol,
                                   SimulateTradeRequest req, LocalDateTime when) {
        String fy = TradeTransaction.computeFinancialYear(when);
        TradeTransaction sell = TradeTransaction.builder()
                .id(SIMULATED_ID)
                .userId(userId)
                .symbol(symbol)
                .type(TradeType.SELL)
                .quantity(req.getQuantity())
                .pricePerUnit(req.getSellPrice())
                .totalAmount(req.getQuantity().multiply(req.getSellPrice()))
                .timestamp(when)
                .financialYear(fy)
                .build();
        List<TradeTransaction> withSell = new ArrayList<>(trades);
        withSell.add(sell);
        TaxSummary before = calculate(userId, fy, trades);
        TaxSummary after = calculate(userId, fy, withSell);
        List<MatchedLot> lots = after.getMatchedLots().stream()
                .filter(l -> SIMULATED_ID.equals(l.getSellTradeId()))
                .toList();
        return new Outcome(before, after, after.getTotalTax().subtract(before.getTotalTax()).setScale(SCALE, ROUND), lots);
    }

    /** Takes {@code amount} out of the buckets, highest rate first. Returns what could not be absorbed. */
    private static BigDecimal offset(BigDecimal amount, TreeMap<BigDecimal, BigDecimal> buckets) {
        BigDecimal left = amount;
        for (Map.Entry<BigDecimal, BigDecimal> e : buckets.entrySet()) {
            if (left.signum() <= 0) break;
            BigDecimal use = left.min(e.getValue());
            e.setValue(e.getValue().subtract(use));
            left = left.subtract(use);
        }
        return left;
    }

    private static BigDecimal taxOn(TreeMap<BigDecimal, BigDecimal> buckets, List<String> steps, String label) {
        BigDecimal tax = BigDecimal.ZERO;
        for (Map.Entry<BigDecimal, BigDecimal> e : buckets.entrySet()) {
            if (e.getValue().signum() <= 0) continue;
            BigDecimal t = e.getValue().multiply(e.getKey()).divide(HUNDRED, SCALE, ROUND);
            steps.add(String.format("%s %s × %s%% = %s", label, money(e.getValue()), e.getKey().stripTrailingZeros().toPlainString(), money(t)));
            tax = tax.add(t);
        }
        return tax.setScale(SCALE, ROUND);
    }

    private static BigDecimal total(Map<BigDecimal, BigDecimal> buckets) {
        return buckets.values().stream().reduce(BigDecimal.ZERO, BigDecimal::add).setScale(SCALE, ROUND);
    }

    private static BigDecimal sum(List<MatchedLot> lots, Boolean longTerm) {
        return lots.stream()
                .filter(l -> longTerm == null || l.isLongTerm() == longTerm)
                .map(MatchedLot::getGain)
                .reduce(BigDecimal.ZERO, BigDecimal::add)
                .setScale(SCALE, ROUND);
    }

    private static void addToStock(Map<String, TaxSummary.StockTaxDetail> perStock, String symbol, BigDecimal qty,
                                   BigDecimal sellPrice, BigDecimal buyPrice, BigDecimal gain, boolean longTerm) {
        TaxSummary.StockTaxDetail d = perStock.computeIfAbsent(symbol, s -> TaxSummary.StockTaxDetail.builder()
                .symbol(s)
                .sharesSold(BigDecimal.ZERO)
                .sellValue(BigDecimal.ZERO)
                .costOfShares(BigDecimal.ZERO)
                .shortTermGain(BigDecimal.ZERO)
                .longTermGain(BigDecimal.ZERO)
                .build());
        d.setSharesSold(d.getSharesSold().add(qty));
        d.setSellValue(d.getSellValue().add(qty.multiply(sellPrice)).setScale(SCALE, ROUND));
        d.setCostOfShares(d.getCostOfShares().add(qty.multiply(buyPrice)).setScale(SCALE, ROUND));
        if (longTerm) d.setLongTermGain(d.getLongTermGain().add(gain));
        else d.setShortTermGain(d.getShortTermGain().add(gain));
    }

    private static String recommend(BigDecimal gain, BigDecimal tax, LocalDate longTermFrom, Long days, BigDecimal saved) {
        if (gain.signum() < 0) {
            return String.format("This sale books a loss of %s. It can be set off against your other capital gains "
                    + "this year, and what is left can be carried forward for 8 years.", money(gain.abs()));
        }
        if (tax.signum() == 0) {
            return "No tax on this sale: the gain is covered by losses or by the yearly long-term exemption.";
        }
        if (longTermFrom != null && saved != null && saved.signum() > 0) {
            return String.format("Selling today adds %s in tax. If you wait %d days, until %s, the shares become long-term "
                    + "and you would save about %s at today's price.", money(tax), days, DAY.format(longTermFrom), money(saved));
        }
        return String.format("Selling today adds %s in tax, including cess. Confirm with a chartered accountant before filing.", money(tax));
    }

    /** Rupees with Indian digit grouping: -₹1,25,000.00 */
    static String money(BigDecimal v) {
        BigDecimal x = (v == null ? BigDecimal.ZERO : v).setScale(2, RoundingMode.HALF_UP);
        String digits = x.abs().toPlainString();
        String whole = digits.substring(0, digits.indexOf('.'));
        String frac = digits.substring(digits.indexOf('.'));
        StringBuilder sb = new StringBuilder();
        if (whole.length() > 3) {
            String head = whole.substring(0, whole.length() - 3);
            for (int i = 0; i < head.length(); i++) {
                if (i > 0 && (head.length() - i) % 2 == 0) sb.append(',');
                sb.append(head.charAt(i));
            }
            sb.append(',').append(whole.substring(whole.length() - 3));
        } else {
            sb.append(whole);
        }
        return (x.signum() < 0 ? "-₹" : "₹") + sb + frac;
    }

    private static String plain(BigDecimal v) {
        return v == null ? "0" : v.stripTrailingZeros().toPlainString();
    }

    private static final class Lot {
        BigDecimal qty;
        final BigDecimal price;
        final LocalDate date;

        Lot(BigDecimal qty, BigDecimal price, LocalDate date) {
            this.qty = qty;
            this.price = price;
            this.date = date;
        }
    }
}
