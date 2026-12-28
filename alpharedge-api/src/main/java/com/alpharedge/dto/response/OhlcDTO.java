package com.alpharedge.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/** One candle. timestamp is epoch milliseconds. */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OhlcDTO {
    private long timestamp;
    private double open;
    private double high;
    private double low;
    private double close;
    private long volume;
}
