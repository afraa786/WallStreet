package com.alpharedge.repository;

import com.alpharedge.document.StockSignal;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface StockSignalRepository extends MongoRepository<StockSignal, String> {

    Optional<StockSignal> findTopByStockIdOrderByComputedAtDesc(String stockId);
}
