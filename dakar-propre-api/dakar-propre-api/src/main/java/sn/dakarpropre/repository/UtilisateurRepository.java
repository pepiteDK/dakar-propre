package sn.dakarpropre.repository;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import sn.dakarpropre.model.Role;
import sn.dakarpropre.model.Utilisateur;

import java.util.List;
import java.util.Optional;

public interface UtilisateurRepository extends JpaRepository<Utilisateur, Long> {

    Optional<Utilisateur> findByTelephone(String telephone);

    boolean existsByTelephone(String telephone);

    boolean existsByEmailIgnoreCase(String email);

    /** Le même e-mail est-il déjà pris par QUELQU'UN D'AUTRE ? (modification du profil) */
    boolean existsByEmailIgnoreCaseAndIdNot(String email, Long id);

    /** Les 10 meilleurs citoyens actifs d'une commune. */
    List<Utilisateur> findTop10ByCommuneIdAndRoleAndActifTrueOrderByPointsDesc(Long communeId, Role role);

    /** Sert à calculer le rang : combien de citoyens ont plus de points que moi. */
    long countByCommuneIdAndRoleAndActifTrueAndPointsGreaterThan(Long communeId, Role role, int points);

    // ---------- Partie ADMIN ----------

    long countByRoleAndActifTrue(Role role);

    /** Recherche par prénom, nom ou téléphone. « motif » vaut "%" pour tout afficher. */
    @Query("select u from Utilisateur u where u.role = :role and " +
           "(lower(u.prenom) like :motif or lower(u.nom) like :motif or u.telephone like :motif)")
    Page<Utilisateur> rechercher(@Param("role") Role role, @Param("motif") String motif, Pageable pageable);
}
