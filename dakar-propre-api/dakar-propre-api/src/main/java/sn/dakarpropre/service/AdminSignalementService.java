package sn.dakarpropre.service;

import jakarta.persistence.criteria.Predicate;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.dto.AdminDtos.*;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.*;
import sn.dakarpropre.repository.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.*;

/** Règles métier de l'espace administrateur. */
@Service
public class AdminSignalementService {

    private final SignalementRepository signalementRepository;
    private final PhotoRepository photoRepository;
    private final HistoriqueStatutRepository historiqueRepository;
    private final TransactionPointsRepository transactionRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final SignalementService signalementService;
    private final NotificationService notificationService;
    private final int pointsParSignalement;

    public AdminSignalementService(SignalementRepository signalementRepository, PhotoRepository photoRepository,
                                   HistoriqueStatutRepository historiqueRepository,
                                   TransactionPointsRepository transactionRepository,
                                   UtilisateurRepository utilisateurRepository,
                                   SignalementService signalementService,
                                   NotificationService notificationService,
                                   @Value("${app.points.par-signalement}") int pointsParSignalement) {
        this.signalementRepository = signalementRepository;
        this.photoRepository = photoRepository;
        this.historiqueRepository = historiqueRepository;
        this.transactionRepository = transactionRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.signalementService = signalementService;
        this.notificationService = notificationService;
        this.pointsParSignalement = pointsParSignalement;
    }

    // =====================================================================
    // Tableau de bord
    // =====================================================================

    @Transactional(readOnly = true)
    public TableauDeBordDto tableauDeBord() {
        LocalDateTime debutDuMois = LocalDate.now().withDayOfMonth(1).atStartOfDay();

        BigDecimal delai = historiqueRepository.delaiMoyenNettoyageJours();
        Double delaiJours = delai == null ? null : delai.setScale(1, RoundingMode.HALF_UP).doubleValue();

        List<CommuneCompte> parCommune = signalementRepository.compterOuvertsParCommune().stream()
                .limit(5)
                .map(l -> new CommuneCompte((String) l[0], (Long) l[1]))
                .toList();

        return new TableauDeBordDto(
                signalementRepository.countByStatut(StatutSignalement.SIGNALE),
                signalementRepository.countByStatut(StatutSignalement.EN_COURS),
                signalementRepository.countByStatut(StatutSignalement.NETTOYE),
                signalementRepository.countByStatut(StatutSignalement.REJETE),
                historiqueRepository.countByNouveauStatutAndCreatedAtGreaterThanEqual(StatutSignalement.NETTOYE, debutDuMois),
                delaiJours,
                utilisateurRepository.countByRoleAndActifTrue(Role.CITOYEN),
                parCommune,
                resumes(signalementRepository.findTop5ByStatutOrderByCreatedAtAsc(StatutSignalement.SIGNALE)));
    }

    // =====================================================================
    // Liste, carte, détail
    // =====================================================================

    /** Liste filtrée et paginée, du plus ancien au plus récent (les plus anciens attendent depuis longtemps). */
    @Transactional(readOnly = true)
    public PageDto<AdminSignalementResumeDto> lister(StatutSignalement statut, Long communeId, String recherche,
                                                     int page, int taille) {
        PageRequest pageable = PageRequest.of(Math.max(page, 0), Math.min(Math.max(taille, 1), 100),
                Sort.by("createdAt").ascending());
        Page<Signalement> resultat = signalementRepository.findAll(filtres(statut, communeId, recherche), pageable);
        return PageDto.de(resultat, resumes(resultat.getContent()));
    }

    /** Points de la carte. Par défaut, seulement ce qui reste à traiter (SIGNALE et EN_COURS). */
    @Transactional(readOnly = true)
    public List<PointCarteDto> carte(boolean inclureNettoyes) {
        List<StatutSignalement> statuts = inclureNettoyes
                ? List.of(StatutSignalement.values())
                : List.of(StatutSignalement.SIGNALE, StatutSignalement.EN_COURS);
        return signalementRepository.findByStatutInOrderByCreatedAtDesc(statuts).stream()
                .map(s -> new PointCarteDto(s.getId(), s.getReference(), s.getLatitude(), s.getLongitude(),
                        s.getStatut(), s.getTypeDechet(), s.getCreatedAt()))
                .toList();
    }

    @Transactional(readOnly = true)
    public AdminSignalementDetailDto detail(Long id) {
        Signalement s = charger(id);
        return detailAdmin(s);
    }

    // =====================================================================
    // Changer le statut : historique + notification + points
    // =====================================================================

    @Transactional
    public AdminSignalementDetailDto changerStatut(Long adminId, Long signalementId, ChangerStatutRequest req) {
        Signalement s = charger(signalementId);
        StatutSignalement ancien = s.getStatut();
        StatutSignalement nouveau = req.statut();

        if (ancien == nouveau) {
            throw ApiException.requeteInvalide("Le signalement est déjà « " + libelle(nouveau) + " ».");
        }
        if (!transitionAutorisee(ancien, nouveau)) {
            throw ApiException.requeteInvalide(
                    "Passage de « " + libelle(ancien) + " » à « " + libelle(nouveau) + " » non autorisé.");
        }

        if (nouveau == StatutSignalement.REJETE && (req.commentaire() == null || req.commentaire().isBlank())) {
            throw ApiException.requeteInvalide("Indique le motif du rejet : il sera envoyé au citoyen.");
        }

        Utilisateur admin = utilisateurRepository.findById(adminId)
                .orElseThrow(() -> ApiException.introuvable("Administrateur introuvable."));
        String commentaire = (req.commentaire() == null || req.commentaire().isBlank()) ? null : req.commentaire().trim();

        // 1. Le statut
        s.setStatut(nouveau);

        // 2. L'historique : qui, quand, de quoi vers quoi
        historiqueRepository.save(new HistoriqueStatut(s, ancien, nouveau, admin, commentaire));

        // 3. Les points, uniquement au passage à NETTOYE et une seule fois par signalement
        Utilisateur citoyen = s.getCitoyen();
        boolean pointsDonnes = false;
        if (nouveau == StatutSignalement.NETTOYE && !transactionRepository.existsBySignalementId(s.getId())) {
            transactionRepository.save(new TransactionPoints(citoyen, s, pointsParSignalement));
            citoyen.setPoints(citoyen.getPoints() + pointsParSignalement);
            pointsDonnes = true;
        }

        // 4. La notification au citoyen
        String titre = switch (nouveau) {
            case EN_COURS -> "Signalement pris en charge";
            case NETTOYE -> pointsDonnes ? "Nettoyé ! +" + pointsParSignalement + " points" : "Nettoyé !";
            case SIGNALE -> "Signalement remis en attente";
            case REJETE -> "Signalement rejeté";
        };
        String messageParDefaut = switch (nouveau) {
            case EN_COURS -> "Une équipe va intervenir.";
            case NETTOYE -> "Le dépôt a été nettoyé. Merci pour votre signalement !";
            case SIGNALE -> "La prise en charge a été reportée.";
            case REJETE -> "Votre signalement n'a pas été retenu.";
        };
        notificationService.notifier(citoyen, s, titre,
                s.getReference() + " – " + (commentaire != null ? commentaire : messageParDefaut));

        return detailAdmin(s);
    }

    /**
     * SIGNALE  → EN_COURS, NETTOYE ou REJETE
     * EN_COURS → NETTOYE, REJETE, ou retour à SIGNALE (prise en charge annulée)
     * NETTOYE  → plus rien : état final (les points sont déjà donnés)
     * REJETE   → plus rien : état final (aucun point)
     */
    static boolean transitionAutorisee(StatutSignalement de, StatutSignalement vers) {
        return switch (de) {
            case SIGNALE -> vers == StatutSignalement.EN_COURS || vers == StatutSignalement.NETTOYE
                    || vers == StatutSignalement.REJETE;
            case EN_COURS -> vers == StatutSignalement.NETTOYE || vers == StatutSignalement.SIGNALE
                    || vers == StatutSignalement.REJETE;
            case NETTOYE, REJETE -> false;
        };
    }

    // =====================================================================
    // Outils internes
    // =====================================================================

    private Signalement charger(Long id) {
        return signalementRepository.findById(id)
                .orElseThrow(() -> ApiException.introuvable("Signalement introuvable."));
    }

    private AdminSignalementDetailDto detailAdmin(Signalement s) {
        Utilisateur c = s.getCitoyen();
        return new AdminSignalementDetailDto(
                signalementService.detailDe(s),
                new CitoyenInfo(c.getId(), c.getPrenom(), c.getNom(), c.getTelephone()));
    }

    /** Transforme une liste d'entités en lignes de liste (photos chargées en une seule requête). */
    private List<AdminSignalementResumeDto> resumes(List<Signalement> liste) {
        if (liste.isEmpty()) return List.of();
        List<Long> ids = liste.stream().map(Signalement::getId).toList();
        Map<Long, String> premierePhoto = new HashMap<>();
        for (Photo p : photoRepository.findBySignalementIdInOrderByIdAsc(ids)) {
            premierePhoto.putIfAbsent(p.getSignalement().getId(), p.getUrl());
        }
        LocalDateTime maintenant = LocalDateTime.now();
        return liste.stream().map(s -> new AdminSignalementResumeDto(
                s.getId(), s.getReference(), s.getDescription(), s.getTypeDechet(), s.getStatut(), s.getAdresse(),
                s.getCommune() != null ? s.getCommune().getNom() : null,
                s.getCitoyen().getPrenom() + " " + s.getCitoyen().getNom(),
                premierePhoto.get(s.getId()),
                ChronoUnit.DAYS.between(s.getCreatedAt(), maintenant),
                s.getCreatedAt())).toList();
    }

    /** Filtres facultatifs de la liste admin, combinés avec ET. */
    private static Specification<Signalement> filtres(StatutSignalement statut, Long communeId, String recherche) {
        return (root, query, cb) -> {
            List<Predicate> conditions = new ArrayList<>();
            if (statut != null) {
                conditions.add(cb.equal(root.get("statut"), statut));
            }
            if (communeId != null) {
                conditions.add(cb.equal(root.get("commune").get("id"), communeId));
            }
            if (recherche != null && !recherche.isBlank()) {
                String motif = "%" + recherche.trim().toLowerCase() + "%";
                conditions.add(cb.or(
                        cb.like(cb.lower(root.<String>get("reference")), motif),
                        cb.like(cb.lower(cb.coalesce(root.<String>get("adresse"), "")), motif),
                        cb.like(cb.lower(cb.coalesce(root.<String>get("description"), "")), motif)));
            }
            return cb.and(conditions.toArray(new Predicate[0]));
        };
    }

    private static String libelle(StatutSignalement statut) {
        return switch (statut) {
            case SIGNALE -> "Signalé";
            case EN_COURS -> "En cours";
            case NETTOYE -> "Nettoyé";
            case REJETE -> "Rejeté";
        };
    }
}
