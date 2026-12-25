package sn.dakarpropre.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import sn.dakarpropre.model.Role;
import sn.dakarpropre.model.Utilisateur;

/** Objets échangés pour l'inscription et la connexion. */
public final class AuthDtos {

    private AuthDtos() { }

    /** 8 caractères minimum, dont au moins une majuscule et un chiffre (mêmes règles que l'appli). */
    public static final String REGLE_MOT_DE_PASSE = "^(?=.*[A-Z])(?=.*\\d).{8,}$";
    public static final String MESSAGE_MOT_DE_PASSE =
            "8 caractères minimum, avec au moins une majuscule et un chiffre";

    public record InscriptionRequest(
            @NotBlank(message = "Le prénom est obligatoire") @Size(max = 80) String prenom,
            @NotBlank(message = "Le nom est obligatoire") @Size(max = 80) String nom,
            @NotBlank(message = "Le téléphone est obligatoire") String telephone,
            @Email(regexp = ".+@.+\\..+", message = "E-mail invalide") @Size(max = 150) String email,
            Long communeId,
            @NotBlank(message = "Le mot de passe est obligatoire")
            @Size(max = 72, message = "72 caractères maximum")
            @Pattern(regexp = REGLE_MOT_DE_PASSE, message = MESSAGE_MOT_DE_PASSE)
            String motDePasse) { }

    public record ConnexionRequest(
            @NotBlank(message = "Le téléphone est obligatoire") String telephone,
            @NotBlank(message = "Le mot de passe est obligatoire") String motDePasse) { }

    // ---------- Mot de passe oublié ----------

    public record DemandeCodeRequest(@NotBlank(message = "Le téléphone est obligatoire") String telephone) { }

    public record VerifierCodeRequest(
            @NotBlank(message = "Le téléphone est obligatoire") String telephone,
            @NotBlank @Pattern(regexp = "\\d{6}", message = "Le code contient 6 chiffres") String code) { }

    /** Jeton à usage unique remis après un code correct. */
    public record CodeVerifieResponse(String jeton) { }

    public record ReinitialiserRequest(
            @NotBlank String jeton,
            @NotBlank(message = "Le mot de passe est obligatoire")
            @Size(max = 72, message = "72 caractères maximum")
            @Pattern(regexp = REGLE_MOT_DE_PASSE, message = MESSAGE_MOT_DE_PASSE)
            String motDePasse) { }

    /** Ce que l'appli reçoit après connexion : le jeton à renvoyer dans chaque requête + l'utilisateur. */
    public record AuthResponse(String token, UtilisateurDto utilisateur) { }

    public record UtilisateurDto(
            Long id,
            String prenom,
            String nom,
            String telephone,
            String email,
            Role role,
            Long communeId,
            String communeNom,
            int points) {

        public static UtilisateurDto de(Utilisateur u) {
            return new UtilisateurDto(
                    u.getId(), u.getPrenom(), u.getNom(), u.getTelephone(), u.getEmail(), u.getRole(),
                    u.getCommune() != null ? u.getCommune().getId() : null,
                    u.getCommune() != null ? u.getCommune().getNom() : null,
                    u.getPoints());
        }
    }
}
