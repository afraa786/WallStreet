package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AlertDTO {
    private String id;
    private String userId;
    private String stockId;
    private String stockName;
    private String symbol;
    private String alertType;
    private BigDecimal targetPrice;
    private Boolean isTriggered;
    private Boolean isActive;
    private LocalDateTime triggeredAt;
    private String notifyEmail;
    private LocalDateTime createdAt;
}
