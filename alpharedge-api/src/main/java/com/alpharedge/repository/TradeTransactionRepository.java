package com.alpharedge.repository;

import com.alpharedge.document.TradeTransaction;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface TradeTransactionRepository extends MongoRepository<TradeTransaction, String> {

    List<TradeTransaction> findByUserIdOrderByTimestampAsc(String userId);

    List<TradeTransaction> findByUserIdAndFinancialYearOrderByTimestampDesc(String userId, String financialYear);

    List<TradeTransaction> findByUserIdOrderByTimestampDesc(String userId);
}
