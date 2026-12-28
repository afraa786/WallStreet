package com.alpharedge.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PastOrPresent;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class AddHoldingRequest {

    @NotBlank(message = "Stock is required")
    @Schema(description = "NSE ticker or Yahoo symbol", example = "RELIANCE.NS")
    private String stockId;

    @NotNull(message = "Quantity is required")
    @DecimalMin(value = "1", message = "Quantity must be at least 1 share")
    private BigDecimal quantity;

    @NotNull(message = "Buy price is required")
    @DecimalMin(value = "0.01", message = "Buy price must be at least 0.01")
    @Schema(description = "Average buy price per share in INR", example = "2450.50")
    private BigDecimal buyPrice;

    @NotNull(message = "Buy date is required")
    @PastOrPresent(message = "Buy date cannot be in the future")
    private LocalDate buyDate;

    private String notes;
}
