package sn.dakarpropre.controller;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import sn.dakarpropre.dto.AuthDtos.*;
import sn.dakarpropre.service.AuthService;
import sn.dakarpropre.service.ReinitialisationService;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;
    private final ReinitialisationService reinitialisationService;

    public AuthController(AuthService authService, ReinitialisationService reinitialisationService) {
        this.authService = authService;
        this.reinitialisationService = reinitialisationService;
    }

    /** POST /api/auth/inscription → crée un compte CITOYEN et renvoie déjà le jeton. */
    @PostMapping("/inscription")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse inscription(@Valid @RequestBody InscriptionRequest req) {
        return authService.inscrire(req);
    }

    /** POST /api/auth/connexion → { token, utilisateur: { …, role } } */
    @PostMapping("/connexion")
    public AuthResponse connexion(@Valid @RequestBody ConnexionRequest req) {
        return authService.connecter(req);
    }

    // ---------------- Mot de passe oublié (3 étapes) ----------------

    /** Étape 1 : POST /api/auth/mot-de-passe-oublie { telephone } → envoie un code par SMS */
    @PostMapping("/mot-de-passe-oublie")
    public Map<String, String> demanderCode(@Valid @RequestBody DemandeCodeRequest req) {
        reinitialisationService.demanderCode(req.telephone());
        // Même réponse que le numéro existe ou non (on ne révèle pas qui a un compte)
        return Map.of("message", "Si ce numéro a un compte, un code vient d'être envoyé par SMS.");
    }

    /** Étape 2 : POST /api/auth/verifier-code { telephone, code } → { jeton } */
    @PostMapping("/verifier-code")
    public CodeVerifieResponse verifierCode(@Valid @RequestBody VerifierCodeRequest req) {
        return new CodeVerifieResponse(reinitialisationService.verifierCode(req.telephone(), req.code()));
    }

    /** Étape 3 : POST /api/auth/reinitialiser { jeton, motDePasse } */
    @PostMapping("/reinitialiser")
    public Map<String, String> reinitialiser(@Valid @RequestBody ReinitialiserRequest req) {
        reinitialisationService.reinitialiser(req.jeton(), req.motDePasse());
        return Map.of("message", "Mot de passe modifié. Tu peux te connecter.");
    }
}
