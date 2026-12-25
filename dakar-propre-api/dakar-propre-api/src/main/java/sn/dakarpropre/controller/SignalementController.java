package sn.dakarpropre.controller;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import sn.dakarpropre.dto.SignalementDtos.CreerSignalementRequest;
import sn.dakarpropre.dto.SignalementDtos.SignalementDetailDto;
import sn.dakarpropre.dto.SignalementDtos.SignalementResumeDto;
import sn.dakarpropre.dto.SignalementDtos.StatistiquesDto;
import sn.dakarpropre.model.StatutSignalement;
import sn.dakarpropre.service.SignalementService;

import java.util.List;

/** Partie CITOYEN : réservée au rôle CITOYEN (voir SecurityConfig). */
@RestController
@RequestMapping("/api/signalements")
public class SignalementController {

    private final SignalementService signalementService;

    public SignalementController(SignalementService signalementService) {
        this.signalementService = signalementService;
    }

    /**
     * POST /api/signalements  (multipart/form-data)
     * Champs texte : typeDechet, latitude, longitude, sourcePosition, precisionM?, description?, adresse?, communeId?
     * Fichiers     : photos (1 à 3), sous le même nom « photos »
     */
    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    public SignalementDetailDto creer(@AuthenticationPrincipal Long citoyenId,
                                      @Valid @ModelAttribute CreerSignalementRequest req,
                                      @RequestPart("photos") List<MultipartFile> photos) {
        return signalementService.creer(citoyenId, req, photos);
    }

    /** GET /api/signalements/mes?statut=EN_COURS (statut facultatif) */
    @GetMapping("/mes")
    public List<SignalementResumeDto> mesSignalements(@AuthenticationPrincipal Long citoyenId,
                                                      @RequestParam(required = false) StatutSignalement statut) {
        return signalementService.mesSignalements(citoyenId, statut);
    }

    /** GET /api/signalements/mes/statistiques → compteurs de l'écran d'accueil */
    @GetMapping("/mes/statistiques")
    public StatistiquesDto statistiques(@AuthenticationPrincipal Long citoyenId) {
        return signalementService.statistiques(citoyenId);
    }

    /** GET /api/signalements/{id} → détail + historique (seulement ses propres signalements) */
    @GetMapping("/{id}")
    public SignalementDetailDto detail(@AuthenticationPrincipal Long citoyenId, @PathVariable Long id) {
        return signalementService.detail(citoyenId, id);
    }
}
