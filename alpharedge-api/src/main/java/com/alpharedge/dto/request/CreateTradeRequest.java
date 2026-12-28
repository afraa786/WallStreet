package com.alpharedge.dto.request;

import com.alpharedge.document.TradeTransaction;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PastOrPresent;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class CreateTradeRequest {

    @NotBlank(message = "Stock symbol is required")
    @Schema(description = "NSE/BSE ticker", example = "INFY")
    private String symbol;

    @NotNull(message = "Trade type is required")
    private TradeTransaction.TradeType type;

    @NotNull(message = "Quantity is required")
    @DecimalMin(value = "1", message = "Quantity must be at least 1 share")
    @Digits(integer = 12, fraction = 0, message = "Quantity must be a whole number of shares")
    private BigDecimal quantity;

    @NotNull(message = "Price per share is required")
    @DecimalMin(value = "0.01", message = "Price per share must be at least 0.01")
    @Schema(description = "INR per share", example = "1520.40")
    private BigDecimal pricePerUnit;

    @NotNull(message = "Trade date is required")
    @PastOrPresent(message = "Trade date cannot be in the future")
    private LocalDateTime timestamp;

    @Schema(example = "Zerodha")
    private String broker;

    private String notes;
}
