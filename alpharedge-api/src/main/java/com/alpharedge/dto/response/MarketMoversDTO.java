package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

/** Biggest gainers and losers among NIFTY 50 stocks today. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class MarketMoversDTO {
    private List<MoverDTO> gainers;
    private List<MoverDTO> losers;
    private LocalDateTime asOf;
}
