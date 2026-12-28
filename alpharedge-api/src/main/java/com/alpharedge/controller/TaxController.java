package com.alpharedge.controller;

import com.alpharedge.document.TradeTransaction;
import com.alpharedge.dto.tax.SimulateTradeRequest;
import com.alpharedge.dto.tax.SimulationResult;
import com.alpharedge.dto.tax.TaxSummary;
import com.alpharedge.engine.EquityTaxRules;
import com.alpharedge.engine.TaxEngineService;
import com.alpharedge.service.TaxReportService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.ZoneId;

@RestController
@RequestMapping("/api/v1/tax")
@RequiredArgsConstructor
@Tag(name = "Tax", description = "Capital gains tax on listed shares (Sections 111A and 112A)")
public class TaxController {

    private final TaxEngineService taxEngine;
    private final TaxReportService reportService;

    @GetMapping("/{userId}/summary")
    @Operation(summary = "Capital gains for a financial year",
            description = "FIFO-matched short-term and long-term gains, loss set-off, the ₹1.25 lakh long-term "
                    + "exemption, tax and cess. Defaults to the current financial year.")
    public TaxSummary summary(@PathVariable String userId,
                              @Parameter(example = "2025-26") @RequestParam(defaultValue = "") String fy) {
        return taxEngine.calculateForUser(userId, resolve(fy));
    }

    @GetMapping("/{userId}/report/pdf")
    @Operation(summary = "Capital gains report (PDF)",
            description = "Summary, every sell matched to its buy, and the calculation steps")
    public ResponseEntity<byte[]> pdf(@PathVariable String userId,
                                      @Parameter(example = "2025-26") @RequestParam(defaultValue = "") String fy) {
        String year = resolve(fy);
        byte[] pdf = reportService.generateTaxReport(taxEngine.calculateForUser(userId, year));
        return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_PDF)
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"capital-gains-FY" + year + ".pdf\"")
                .header(HttpHeaders.CACHE_CONTROL, "no-store")
                .body(pdf);
    }

    @PostMapping("/{userId}/simulate")
    @Operation(summary = "What-if sale",
            description = "Tax a sale would add if made today, and if made once the shares turn long-term. Nothing is saved.")
    public SimulationResult simulate(@PathVariable String userId, @Valid @RequestBody SimulateTradeRequest request) {
        return taxEngine.simulate(userId, request);
    }

    private static String resolve(String fy) {
        if (fy != null && !fy.isBlank()) {
            EquityTaxRules.startYear(fy.trim()); // validates the format
            return fy.trim();
        }
        return TradeTransaction.computeFinancialYear(LocalDateTime.now(ZoneId.of("Asia/Kolkata")));
    }
}
