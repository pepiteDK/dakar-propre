package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import sn.dakarpropre.model.TransactionPoints;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface TransactionPointsRepository extends JpaRepository<TransactionPoints, Long> {

    List<TransactionPoints> findBySignalementIdIn(Collection<Long> signalementIds);

    Optional<TransactionPoints> findBySignalementId(Long signalementId);

    boolean existsBySignalementId(Long signalementId);
}
