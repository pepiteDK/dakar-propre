package sn.dakarpropre.service;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.dto.AuthDtos.AuthResponse;
import sn.dakarpropre.dto.AuthDtos.ConnexionRequest;
import sn.dakarpropre.dto.AuthDtos.InscriptionRequest;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.Commune;
import sn.dakarpropre.model.Role;
import sn.dakarpropre.model.Utilisateur;
import sn.dakarpropre.repository.CommuneRepository;
import sn.dakarpropre.repository.UtilisateurRepository;
import sn.dakarpropre.security.JwtService;

@Service
public class AuthService {

    private final UtilisateurRepository utilisateurRepository;
    private final CommuneRepository communeRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    public AuthService(UtilisateurRepository utilisateurRepository, CommuneRepository communeRepository,
                       PasswordEncoder passwordEncoder, JwtService jwtService) {
        this.utilisateurRepository = utilisateurRepository;
        this.communeRepository = communeRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
    }

    /** L'inscription crée TOUJOURS un compte CITOYEN : un admin ne se crée pas depuis l'appli. */
    @Transactional
    public AuthResponse inscrire(InscriptionRequest req) {
        String telephone = normaliserTelephone(req.telephone());
        if (utilisateurRepository.existsByTelephone(telephone)) {
            throw ApiException.conflit("Ce numéro de téléphone a déjà un compte.");
        }
        String email = (req.email() == null || req.email().isBlank()) ? null : req.email().trim().toLowerCase();
        if (email != null && utilisateurRepository.existsByEmailIgnoreCase(email)) {
            throw ApiException.conflit("Cet e-mail est déjà utilisé.");
        }

        Utilisateur u = new Utilisateur();
        u.setPrenom(req.prenom().trim());
        u.setNom(req.nom().trim());
        u.setTelephone(telephone);
        u.setEmail(email);
        u.setMotDePasse(passwordEncoder.encode(req.motDePasse()));
        u.setRole(Role.CITOYEN);
        if (req.communeId() != null) {
            Commune commune = communeRepository.findById(req.communeId())
                    .orElseThrow(() -> ApiException.requeteInvalide("Commune inconnue."));
            u.setCommune(commune);
        }
        utilisateurRepository.save(u);

        return new AuthResponse(jwtService.generer(u), UtilisateurDto.de(u));
    }

    /** Même écran de connexion pour tout le monde : le rôle renvoyé décide de l'interface. */
    @Transactional(readOnly = true)
    public AuthResponse connecter(ConnexionRequest req) {
        String telephone = normaliserTelephone(req.telephone());
        Utilisateur u = utilisateurRepository.findByTelephone(telephone)
                .filter(x -> passwordEncoder.matches(req.motDePasse(), x.getMotDePasse()))
                // Même message dans les deux cas : on ne dit pas si le numéro existe
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "Téléphone ou mot de passe incorrect."));

        if (!u.isActif()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Ce compte est désactivé.");
        }
        return new AuthResponse(jwtService.generer(u), UtilisateurDto.de(u));
    }

    /**
     * Accepte « 77 123 45 67 », « +221771234567 » ou « 00221 77… » et garde les 9 chiffres.
     * Numéros sénégalais : 9 chiffres commençant par 7 (mobile) ou 3 (fixe).
     */
    static String normaliserTelephone(String brut) {
        String chiffres = brut == null ? "" : brut.replaceAll("[^0-9]", "");
        if (chiffres.startsWith("00221")) chiffres = chiffres.substring(5);
        else if (chiffres.startsWith("221") && chiffres.length() == 12) chiffres = chiffres.substring(3);
        if (!chiffres.matches("[37][0-9]{8}")) {
            throw ApiException.requeteInvalide("Numéro de téléphone invalide : 9 chiffres, commençant par 7 ou 3.");
        }
        return chiffres;
    }
}
