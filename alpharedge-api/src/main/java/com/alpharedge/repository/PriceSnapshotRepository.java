package com.alpharedge.repository;

import com.alpharedge.document.PriceSnapshot;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface PriceSnapshotRepository extends MongoRepository<PriceSnapshot, String> {

    Optional<PriceSnapshot> findTopByStockIdOrderByFetchedAtDesc(String stockId);

    List<PriceSnapshot> findByStockIdAndFetchedAtAfterOrderByFetchedAtDesc(String stockId, LocalDateTime after);
}
