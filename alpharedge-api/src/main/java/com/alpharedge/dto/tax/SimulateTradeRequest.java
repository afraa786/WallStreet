package com.alpharedge.dto.tax;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "A sale to test before placing it. Nothing is saved.")
public class SimulateTradeRequest {

    @NotBlank(message = "Stock symbol is required")
    @Schema(example = "ICICIBANK")
    private String symbol;

    @NotNull(message = "Quantity is required")
    @DecimalMin(value = "1", message = "Quantity must be at least 1 share")
    @Digits(integer = 12, fraction = 0, message = "Quantity must be a whole number of shares")
    private BigDecimal quantity;

    @NotNull(message = "Sell price is required")
    @DecimalMin(value = "0.01", message = "Sell price must be greater than 0")
    @Schema(description = "INR per share", example = "1248.10")
    private BigDecimal sellPrice;
}
