package com.alpharedge.mapper;

import com.alpharedge.document.Holding;
import com.alpharedge.document.Portfolio;
import com.alpharedge.document.PriceAlert;
import com.alpharedge.document.PriceSnapshot;
import com.alpharedge.document.StockSignal;
import com.alpharedge.document.TrackedStock;
import com.alpharedge.dto.response.AlertDTO;
import com.alpharedge.dto.response.HoldingSummaryDTO;
import com.alpharedge.dto.response.PortfolioDTO;
import com.alpharedge.dto.response.PriceSnapshotDTO;
import com.alpharedge.dto.response.StockSignalDTO;
import com.alpharedge.dto.response.TrackedStockDTO;
import org.mapstruct.Mapper;
import org.mapstruct.ReportingPolicy;

@Mapper(componentModel = "spring", unmappedTargetPolicy = ReportingPolicy.IGNORE)
public interface StockMapper {

    TrackedStockDTO toDTO(TrackedStock stock);

    PriceSnapshotDTO toDTO(PriceSnapshot snapshot);

    StockSignalDTO toDTO(StockSignal signal);

    AlertDTO toDTO(PriceAlert alert);

    PortfolioDTO toDTO(Portfolio portfolio);

    HoldingSummaryDTO toDTO(Holding holding);
}
