package sn.dakarpropre.service;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import sn.dakarpropre.dto.SignalementDtos.CreerSignalementRequest;
import sn.dakarpropre.dto.SignalementDtos.HistoriqueDto;
import sn.dakarpropre.dto.SignalementDtos.SignalementDetailDto;
import sn.dakarpropre.dto.SignalementDtos.SignalementResumeDto;
import sn.dakarpropre.dto.SignalementDtos.StatistiquesDto;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.*;
import sn.dakarpropre.repository.*;

import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class SignalementService {

    public static final int MAX_PHOTOS = 3;

    private final SignalementRepository signalementRepository;
    private final PhotoRepository photoRepository;
    private final HistoriqueStatutRepository historiqueRepository;
    private final TransactionPointsRepository transactionRepository;
    private final UtilisateurRepository utilisateurRepository;
    private final CommuneRepository communeRepository;
    private final StockageService stockageService;
    private final NotificationService notificationService;

    public SignalementService(SignalementRepository signalementRepository, PhotoRepository photoRepository,
                              HistoriqueStatutRepository historiqueRepository,
                              TransactionPointsRepository transactionRepository,
                              UtilisateurRepository utilisateurRepository, CommuneRepository communeRepository,
                              StockageService stockageService, NotificationService notificationService) {
        this.signalementRepository = signalementRepository;
        this.photoRepository = photoRepository;
        this.historiqueRepository = historiqueRepository;
        this.transactionRepository = transactionRepository;
        this.utilisateurRepository = utilisateurRepository;
        this.communeRepository = communeRepository;
        this.stockageService = stockageService;
        this.notificationService = notificationService;
    }

    /**
     * Crée un signalement : enregistre les photos, la première ligne d'historique (→ SIGNALE)
     * et une notification « Signalement reçu ». Tout est annulé si une étape échoue.
     */
    @Transactional
    public SignalementDetailDto creer(Long citoyenId, CreerSignalementRequest req, List<MultipartFile> photos) {
        List<MultipartFile> vraiesPhotos = photos == null ? List.of()
                : photos.stream().filter(p -> p != null && !p.isEmpty()).toList();
        if (vraiesPhotos.isEmpty()) {
            throw ApiException.requeteInvalide("Ajoute au moins une photo du dépôt.");
        }
        if (vraiesPhotos.size() > MAX_PHOTOS) {
            throw ApiException.requeteInvalide("3 photos maximum.");
        }

        Utilisateur citoyen = utilisateurRepository.findById(citoyenId)
                .orElseThrow(() -> ApiException.introuvable("Utilisateur introuvable."));

        Signalement s = new Signalement();
        s.setCitoyen(citoyen);
        s.setDescription(vide(req.description()) ? null : req.description().trim());
        s.setTypeDechet(req.typeDechet());
        s.setLatitude(req.latitude());
        s.setLongitude(req.longitude());
        s.setSourcePosition(req.sourcePosition());
        // Une épingle placée à la main n'a pas de précision GPS (contrainte aussi en base)
        s.setPrecisionM(req.sourcePosition() == SourcePosition.GPS ? req.precisionM() : null);
        s.setAdresse(vide(req.adresse()) ? null : req.adresse().trim());
        if (req.communeId() != null) {
            s.setCommune(communeRepository.findById(req.communeId())
                    .orElseThrow(() -> ApiException.requeteInvalide("Commune inconnue.")));
        }
        s.setStatut(StatutSignalement.SIGNALE);
        // saveAndFlush : la base génère la référence DP-xxxx, qu'on relit tout de suite
        signalementRepository.saveAndFlush(s);

        for (MultipartFile fichier : vraiesPhotos) {
            photoRepository.save(new Photo(s, stockageService.enregistrerPhoto(fichier)));
        }
        historiqueRepository.save(new HistoriqueStatut(s, null, StatutSignalement.SIGNALE, citoyen, null));
        notificationService.notifier(citoyen, s, "Signalement reçu",
                s.getReference() + " – Merci ! La mairie a bien reçu votre signalement.");

        return detailDe(s);
    }

    /** Liste « Mes signalements », avec un filtre facultatif par statut. */
    @Transactional(readOnly = true)
    public List<SignalementResumeDto> mesSignalements(Long citoyenId, StatutSignalement statut) {
        List<Signalement> liste = statut == null
                ? signalementRepository.findByCitoyenIdOrderByCreatedAtDesc(citoyenId)
                : signalementRepository.findByCitoyenIdAndStatutOrderByCreatedAtDesc(citoyenId, statut);
        if (liste.isEmpty()) return List.of();

        List<Long> ids = liste.stream().map(Signalement::getId).toList();

        // Première photo de chaque signalement (2 requêtes au total, pas une par ligne)
        Map<Long, String> premierePhoto = new HashMap<>();
        for (Photo p : photoRepository.findBySignalementIdInOrderByIdAsc(ids)) {
            premierePhoto.putIfAbsent(p.getSignalement().getId(), p.getUrl());
        }
        Map<Long, Integer> points = new HashMap<>();
        for (TransactionPoints t : transactionRepository.findBySignalementIdIn(ids)) {
            points.put(t.getSignalement().getId(), t.getPoints());
        }

        return liste.stream().map(s -> new SignalementResumeDto(
                s.getId(), s.getReference(), s.getDescription(), s.getTypeDechet(), s.getStatut(),
                s.getAdresse(),
                s.getCommune() != null ? s.getCommune().getNom() : null,
                premierePhoto.get(s.getId()),
                points.get(s.getId()),
                s.getLatitude(),
                s.getLongitude(),
                s.getCreatedAt())).toList();
    }

    /** Détail d'un signalement : uniquement si c'est le citoyen connecté qui l'a créé. */
    @Transactional(readOnly = true)
    public SignalementDetailDto detail(Long citoyenId, Long signalementId) {
        Signalement s = signalementRepository.findByIdAndCitoyenId(signalementId, citoyenId)
                .orElseThrow(() -> ApiException.introuvable("Signalement introuvable."));
        return detailDe(s);
    }

    @Transactional(readOnly = true)
    public StatistiquesDto statistiques(Long citoyenId) {
        Map<StatutSignalement, Long> parStatut = new LinkedHashMap<>();
        for (Object[] ligne : signalementRepository.compterParStatut(citoyenId)) {
            parStatut.put((StatutSignalement) ligne[0], (Long) ligne[1]);
        }
        long signales = parStatut.getOrDefault(StatutSignalement.SIGNALE, 0L);
        long enCours = parStatut.getOrDefault(StatutSignalement.EN_COURS, 0L);
        long nettoyes = parStatut.getOrDefault(StatutSignalement.NETTOYE, 0L);
        long rejetes = parStatut.getOrDefault(StatutSignalement.REJETE, 0L);
        return new StatistiquesDto(signales + enCours + nettoyes + rejetes, signales, enCours, nettoyes, rejetes);
    }

    /** Construit le DTO de détail (réutilisé plus tard par la partie admin). */
    SignalementDetailDto detailDe(Signalement s) {
        List<String> photos = photoRepository.findBySignalementIdOrderByIdAsc(s.getId())
                .stream().map(Photo::getUrl).toList();
        List<HistoriqueDto> historique = historiqueRepository.findBySignalementIdOrderByCreatedAtAscIdAsc(s.getId())
                .stream()
                .map(h -> new HistoriqueDto(h.getAncienStatut(), h.getNouveauStatut(), h.getCommentaire(), h.getCreatedAt()))
                .toList();
        Integer points = transactionRepository.findBySignalementId(s.getId())
                .map(TransactionPoints::getPoints).orElse(null);

        return new SignalementDetailDto(
                s.getId(), s.getReference(), s.getDescription(), s.getTypeDechet(),
                s.getLatitude(), s.getLongitude(), s.getPrecisionM(), s.getSourcePosition(), s.getAdresse(),
                s.getCommune() != null ? s.getCommune().getId() : null,
                s.getCommune() != null ? s.getCommune().getNom() : null,
                s.getStatut(), photos, historique, points, s.getCreatedAt(), s.getUpdatedAt());
    }

    private static boolean vide(String texte) {
        return texte == null || texte.isBlank();
    }
}
