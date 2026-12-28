package com.alpharedge.repository;

import com.alpharedge.document.TrackedStock;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface TrackedStockRepository extends MongoRepository<TrackedStock, String> {

    Optional<TrackedStock> findByStockId(String stockId);

    List<TrackedStock> findByIsActiveTrue();
}
