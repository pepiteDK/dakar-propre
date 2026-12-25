package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import sn.dakarpropre.model.CodeReinitialisation;

import java.time.LocalDateTime;
import java.util.Optional;

public interface CodeReinitialisationRepository extends JpaRepository<CodeReinitialisation, Long> {

    /** Le dernier code encore utilisable de cet utilisateur. */
    Optional<CodeReinitialisation> findTopByUtilisateurIdAndUtiliseFalseOrderByCreatedAtDesc(Long utilisateurId);

    Optional<CodeReinitialisation> findByJetonAndUtiliseFalse(String jeton);

    /** Anti-abus : combien de codes demandés récemment. */
    long countByUtilisateurIdAndCreatedAtAfter(Long utilisateurId, LocalDateTime depuis);

    /** Un nouveau code annule les anciens. */
    @Modifying
    @Query("update CodeReinitialisation c set c.utilise = true where c.utilisateur.id = :id and c.utilise = false")
    int annulerLesCodesEnCours(@Param("id") Long utilisateurId);
}
