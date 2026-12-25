package sn.dakarpropre.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import org.springframework.data.domain.Page;
import sn.dakarpropre.dto.SignalementDtos.SignalementDetailDto;
import sn.dakarpropre.model.StatutSignalement;
import sn.dakarpropre.model.TypeDechet;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/** Objets échangés avec l'espace administrateur. */
public final class AdminDtos {

    private AdminDtos() { }

    /** Une page de résultats (liste paginée). */
    public record PageDto<T>(List<T> contenu, int page, int taille, long totalElements, int totalPages) {
        public static <T> PageDto<T> de(Page<?> page, List<T> contenu) {
            return new PageDto<>(contenu, page.getNumber(), page.getSize(), page.getTotalElements(), page.getTotalPages());
        }
    }

    /** Une ligne de la liste « Signalements » côté admin. */
    public record AdminSignalementResumeDto(
            Long id,
            String reference,
            String description,
            TypeDechet typeDechet,
            StatutSignalement statut,
            String adresse,
            String communeNom,
            String citoyenNom,
            String photoUrl,
            long joursDepuisSignalement,
            LocalDateTime createdAt) { }

    /** Écran « Traiter un signalement » : le détail + qui l'a envoyé. */
    public record AdminSignalementDetailDto(SignalementDetailDto signalement, CitoyenInfo citoyen) { }

    public record CitoyenInfo(Long id, String prenom, String nom, String telephone) { }

    /** Un point sur la carte des signalements. */
    public record PointCarteDto(
            Long id,
            String reference,
            BigDecimal latitude,
            BigDecimal longitude,
            StatutSignalement statut,
            TypeDechet typeDechet,
            LocalDateTime createdAt) { }

    /** Corps de PATCH /api/admin/signalements/{id}/statut */
    public record ChangerStatutRequest(
            @NotNull(message = "Le nouveau statut est obligatoire") StatutSignalement statut,
            @Size(max = 255, message = "255 caractères maximum") String commentaire) { }

    public record CommuneCompte(String commune, long nombre) { }

    public record TableauDeBordDto(
            long signales,
            long enCours,
            long nettoyes,
            long rejetes,
            long nettoyesCeMois,
            Double delaiMoyenJours,
            long citoyensActifs,
            List<CommuneCompte> ouvertsParCommune,
            List<AdminSignalementResumeDto> prioritaires) { }

    /** Une ligne de la liste des citoyens. */
    public record AdminCitoyenDto(
            Long id,
            String prenom,
            String nom,
            String telephone,
            String email,
            String communeNom,
            int points,
            boolean actif,
            long nombreSignalements,
            LocalDateTime createdAt) { }

    public record ActiverCompteRequest(@NotNull Boolean actif) { }

    /** Un admin crée un autre compte admin (l'inscription publique ne crée que des citoyens). */
    public record CreerAdminRequest(
            @NotBlank @Size(max = 80) String prenom,
            @NotBlank @Size(max = 80) String nom,
            @NotBlank String telephone,
            @Email(regexp = ".+@.+\\..+", message = "E-mail invalide") @Size(max = 150) String email,
            @NotBlank @Size(max = 72)
            @Pattern(regexp = AuthDtos.REGLE_MOT_DE_PASSE, message = AuthDtos.MESSAGE_MOT_DE_PASSE)
            String motDePasse) { }
}
