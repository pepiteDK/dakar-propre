package sn.dakarpropre.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.dto.SignalementDtos.StatistiquesDto;

import java.time.LocalDateTime;
import java.util.List;

/** Profil, points, classement, notifications et communes. */
public final class ProfilDtos {

    private ProfilDtos() { }

    public record ProfilDto(
            UtilisateurDto utilisateur,
            String niveau,
            String prochainNiveau,
            Integer pointsPourProchainNiveau,
            Long rangCommune,
            StatistiquesDto statistiques) { }

    public record EntreeClassement(long rang, String nom, int points, boolean moi) { }

    public record ClassementDto(String communeNom, List<EntreeClassement> top, EntreeClassement moi) { }

    public record FcmTokenRequest(@NotBlank String token) { }

    public record NotificationDto(
            Long id,
            String titre,
            String message,
            boolean lu,
            Long signalementId,
            LocalDateTime createdAt) { }

    public record NotificationsDto(long nonLues, List<NotificationDto> notifications) { }

    public record CommuneDto(Long id, String nom) { }

    /** PUT /api/profil : le téléphone ne change pas (c'est l'identifiant de connexion). */
    public record ModifierProfilRequest(
            @NotBlank(message = "Le prénom est obligatoire") @Size(max = 80) String prenom,
            @NotBlank(message = "Le nom est obligatoire") @Size(max = 80) String nom,
            @Email(regexp = ".+@.+\\..+", message = "E-mail invalide") @Size(max = 150) String email,
            Long communeId) { }

    /** PUT /api/profil/mot-de-passe : l'ancien mot de passe est exigé. */
    public record ChangerMotDePasseRequest(
            @NotBlank(message = "Indique ton mot de passe actuel") String ancienMotDePasse,
            @NotBlank(message = "Le nouveau mot de passe est obligatoire")
            @Size(max = 72, message = "72 caractères maximum")
            @Pattern(regexp = AuthDtos.REGLE_MOT_DE_PASSE, message = AuthDtos.MESSAGE_MOT_DE_PASSE)
            String nouveauMotDePasse) { }
}
