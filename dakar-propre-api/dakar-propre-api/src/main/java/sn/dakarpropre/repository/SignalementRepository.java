package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import sn.dakarpropre.model.Signalement;
import sn.dakarpropre.model.StatutSignalement;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface SignalementRepository extends JpaRepository<Signalement, Long>, JpaSpecificationExecutor<Signalement> {

    // ---------- Partie ADMIN ----------

    long countByStatut(StatutSignalement statut);

    /** Les plus anciens signalements encore en attente : à traiter en priorité. */
    List<Signalement> findTop5ByStatutOrderByCreatedAtAsc(StatutSignalement statut);

    /** Pour la carte : tous les signalements d'un ou plusieurs statuts. */
    List<Signalement> findByStatutInOrderByCreatedAtDesc(Collection<StatutSignalement> statuts);

    /** Signalements encore à traiter (SIGNALE ou EN_COURS), regroupés par commune : [nom de la commune, nombre]. */
    @Query("select c.nom, count(s) from Signalement s join s.commune c " +
           "where s.statut in (sn.dakarpropre.model.StatutSignalement.SIGNALE, sn.dakarpropre.model.StatutSignalement.EN_COURS) " +
           "group by c.nom order by count(s) desc")
    List<Object[]> compterOuvertsParCommune();

    /** Nombre de signalements par citoyen : [id du citoyen, nombre]. */
    @Query("select s.citoyen.id, count(s) from Signalement s where s.citoyen.id in :ids group by s.citoyen.id")
    List<Object[]> compterParCitoyen(@Param("ids") Collection<Long> ids);

    // ---------- Partie CITOYEN ----------

    List<Signalement> findByCitoyenIdOrderByCreatedAtDesc(Long citoyenId);

    List<Signalement> findByCitoyenIdAndStatutOrderByCreatedAtDesc(Long citoyenId, StatutSignalement statut);

    /** Un citoyen ne peut ouvrir que SES signalements. */
    Optional<Signalement> findByIdAndCitoyenId(Long id, Long citoyenId);

    /** Nombre de signalements du citoyen par statut : [statut, nombre]. */
    @Query("select s.statut, count(s) from Signalement s where s.citoyen.id = :citoyenId group by s.statut")
    List<Object[]> compterParStatut(@Param("citoyenId") Long citoyenId);
}
