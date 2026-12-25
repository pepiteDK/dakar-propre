package sn.dakarpropre.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import sn.dakarpropre.model.SourcePosition;
import sn.dakarpropre.model.StatutSignalement;
import sn.dakarpropre.model.TypeDechet;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** Objets échangés pour les signalements. */
public final class SignalementDtos {

    private SignalementDtos() { }

    /**
     * Champs texte du formulaire multipart « Nouveau signalement ».
     * Les photos arrivent à côté, dans la partie « photos ».
     */
    public record CreerSignalementRequest(
            @Size(max = 250, message = "250 caractères maximum") String description,
            @NotNull(message = "Le type de déchets est obligatoire") TypeDechet typeDechet,
            @NotNull(message = "La latitude est obligatoire")
            @DecimalMin(value = "-90") @DecimalMax(value = "90") BigDecimal latitude,
            @NotNull(message = "La longitude est obligatoire")
            @DecimalMin(value = "-180") @DecimalMax(value = "180") BigDecimal longitude,
            @PositiveOrZero Integer precisionM,
            @NotNull(message = "Indique GPS ou MANUELLE") SourcePosition sourcePosition,
            @Size(max = 255) String adresse,
            Long communeId) { }

    /** Une ligne de la liste « Mes signalements ». */
    public record SignalementResumeDto(
            Long id,
            String reference,
            String description,
            TypeDechet typeDechet,
            StatutSignalement statut,
            String adresse,
            String communeNom,
            String photoUrl,
            Integer pointsGagnes,
            BigDecimal latitude,
            BigDecimal longitude,
            LocalDateTime createdAt) { }

    /** L'écran « Détail & suivi ». */
    public record SignalementDetailDto(
            Long id,
            String reference,
            String description,
            TypeDechet typeDechet,
            BigDecimal latitude,
            BigDecimal longitude,
            Integer precisionM,
            SourcePosition sourcePosition,
            String adresse,
            Long communeId,
            String communeNom,
            StatutSignalement statut,
            List<String> photos,
            List<HistoriqueDto> historique,
            Integer pointsGagnes,
            LocalDateTime createdAt,
            LocalDateTime updatedAt) { }

    public record HistoriqueDto(
            StatutSignalement ancienStatut,
            StatutSignalement nouveauStatut,
            String commentaire,
            LocalDateTime date) { }

    /** Compteurs de l'écran d'accueil. */
    public record StatistiquesDto(long total, long signales, long enCours, long nettoyes, long rejetes) { }
}
