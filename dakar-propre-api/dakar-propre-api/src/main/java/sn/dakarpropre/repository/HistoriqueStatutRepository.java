package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import sn.dakarpropre.model.HistoriqueStatut;
import sn.dakarpropre.model.StatutSignalement;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public interface HistoriqueStatutRepository extends JpaRepository<HistoriqueStatut, Long> {

    List<HistoriqueStatut> findBySignalementIdOrderByCreatedAtAscIdAsc(Long signalementId);

    /** Ex. : combien de passages à NETTOYE depuis le 1er du mois. */
    long countByNouveauStatutAndCreatedAtGreaterThanEqual(StatutSignalement statut, LocalDateTime depuis);

    /** Délai moyen, en jours, entre le signalement et son nettoyage (SQL natif PostgreSQL). */
    @Query(value = """
            SELECT AVG(EXTRACT(EPOCH FROM (h.created_at - s.created_at)) / 86400.0)
            FROM historique_statuts h
            JOIN signalements s ON s.id = h.signalement_id
            WHERE h.nouveau_statut = 'NETTOYE'
            """, nativeQuery = true)
    BigDecimal delaiMoyenNettoyageJours();
}
