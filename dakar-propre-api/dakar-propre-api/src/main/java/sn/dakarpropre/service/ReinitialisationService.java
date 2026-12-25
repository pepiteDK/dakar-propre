package sn.dakarpropre.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.CodeReinitialisation;
import sn.dakarpropre.model.Utilisateur;
import sn.dakarpropre.repository.CodeReinitialisationRepository;
import sn.dakarpropre.repository.UtilisateurRepository;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * « Mot de passe oublié » en 3 étapes :
 *   1. demanderCode(telephone)              → un code à 6 chiffres part par SMS (valable 10 min)
 *   2. verifierCode(telephone, code)        → si le code est bon, l'appli reçoit un jeton à usage unique
 *   3. reinitialiser(jeton, nouveauMdp)     → le mot de passe est remplacé, le jeton ne sert plus
 *
 * Règles de sécurité :
 *   • le code est haché en base (comme un mot de passe) ;
 *   • 5 essais maximum par code, puis il faut en redemander un ;
 *   • 3 demandes de code maximum par heure et par numéro (anti-harcèlement par SMS) ;
 *   • l'étape 1 répond toujours la même chose : on ne révèle pas si un numéro a un compte.
 */
@Service
public class ReinitialisationService {

    private static final Logger log = LoggerFactory.getLogger(ReinitialisationService.class);

    private static final int DUREE_CODE_MINUTES = 10;
    private static final int ESSAIS_MAX = 5;
    private static final int DEMANDES_MAX_PAR_HEURE = 3;
    private static final SecureRandom HASARD = new SecureRandom();

    private final UtilisateurRepository utilisateurRepository;
    private final CodeReinitialisationRepository codeRepository;
    private final PasswordEncoder passwordEncoder;
    private final SmsService smsService;

    public ReinitialisationService(UtilisateurRepository utilisateurRepository,
                                   CodeReinitialisationRepository codeRepository,
                                   PasswordEncoder passwordEncoder, SmsService smsService) {
        this.utilisateurRepository = utilisateurRepository;
        this.codeRepository = codeRepository;
        this.passwordEncoder = passwordEncoder;
        this.smsService = smsService;
    }

    // ------------------------------------------------------------------ 1
    @Transactional
    public void demanderCode(String telephoneSaisi) {
        String telephone = AuthService.normaliserTelephone(telephoneSaisi);
        Utilisateur u = utilisateurRepository.findByTelephone(telephone).filter(Utilisateur::isActif).orElse(null);
        if (u == null) {
            // Numéro inconnu : on ne dit rien de différent à l'appli (sinon on pourrait tester des numéros)
            log.info("Mot de passe oublié : aucun compte actif pour le numéro reçu ****{}", telephone.substring(5));
            return;
        }
        if (codeRepository.countByUtilisateurIdAndCreatedAtAfter(u.getId(), LocalDateTime.now().minusHours(1))
                >= DEMANDES_MAX_PAR_HEURE) {
            throw new ApiException(org.springframework.http.HttpStatus.TOO_MANY_REQUESTS,
                    "Trop de demandes de code. Réessaie dans une heure.");
        }

        codeRepository.annulerLesCodesEnCours(u.getId());
        String code = String.format("%06d", HASARD.nextInt(1_000_000));
        codeRepository.save(new CodeReinitialisation(u, passwordEncoder.encode(code),
                LocalDateTime.now().plusMinutes(DUREE_CODE_MINUTES)));

        smsService.envoyer(telephone, "Dakar Propre : votre code de réinitialisation est " + code
                + ". Il expire dans " + DUREE_CODE_MINUTES + " minutes. Ne le partagez avec personne.");
    }

    // ------------------------------------------------------------------ 2
    /**
     * noRollbackFor : quand le code est faux, on lève une erreur MAIS on garde le compteur d'essais
     * (sans ça, l'annulation de la transaction effacerait l'essai raté).
     */
    @Transactional(noRollbackFor = ApiException.class)
    public String verifierCode(String telephoneSaisi, String code) {
        String telephone = AuthService.normaliserTelephone(telephoneSaisi);
        CodeReinitialisation c = utilisateurRepository.findByTelephone(telephone)
                .flatMap(u -> codeRepository.findTopByUtilisateurIdAndUtiliseFalseOrderByCreatedAtDesc(u.getId()))
                .filter(x -> x.getJeton() == null)
                .orElseThrow(() -> ApiException.requeteInvalide("Aucun code en cours. Demande un nouveau code."));

        if (c.estExpire()) {
            c.setUtilise(true);
            throw ApiException.requeteInvalide("Ce code a expiré. Demande un nouveau code.");
        }
        if (c.getTentatives() >= ESSAIS_MAX) {
            c.setUtilise(true);
            throw ApiException.requeteInvalide("Trop d'essais. Demande un nouveau code.");
        }
        if (!passwordEncoder.matches(code, c.getCodeHash())) {
            c.setTentatives(c.getTentatives() + 1);
            int restants = ESSAIS_MAX - c.getTentatives();
            if (restants == 0) c.setUtilise(true);
            throw ApiException.requeteInvalide(restants > 0
                    ? "Code incorrect. Il te reste " + restants + " essai" + (restants > 1 ? "s" : "") + "."
                    : "Code incorrect. Demande un nouveau code.");
        }

        // Code correct : on remet un jeton aléatoire, valable 10 minutes pour choisir le mot de passe
        String jeton = UUID.randomUUID().toString().replace("-", "") + UUID.randomUUID().toString().replace("-", "");
        c.setJeton(jeton);
        c.setExpireLe(LocalDateTime.now().plusMinutes(DUREE_CODE_MINUTES));
        return jeton;
    }

    // ------------------------------------------------------------------ 3
    @Transactional(noRollbackFor = ApiException.class)
    public void reinitialiser(String jeton, String nouveauMotDePasse) {
        CodeReinitialisation c = codeRepository.findByJetonAndUtiliseFalse(jeton)
                .orElseThrow(() -> ApiException.requeteInvalide("Lien de réinitialisation invalide. Recommence."));
        if (c.estExpire()) {
            c.setUtilise(true);
            throw ApiException.requeteInvalide("Le délai est dépassé. Recommence la procédure.");
        }
        Utilisateur u = c.getUtilisateur();
        u.setMotDePasse(passwordEncoder.encode(nouveauMotDePasse));
        c.setUtilise(true);
        log.info("Mot de passe réinitialisé pour l'utilisateur {}", u.getId());
    }
}
