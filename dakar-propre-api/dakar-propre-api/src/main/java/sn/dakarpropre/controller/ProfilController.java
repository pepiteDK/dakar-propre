package sn.dakarpropre.controller;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.dto.ProfilDtos.ChangerMotDePasseRequest;
import sn.dakarpropre.dto.ProfilDtos.ClassementDto;
import sn.dakarpropre.dto.ProfilDtos.FcmTokenRequest;
import sn.dakarpropre.dto.ProfilDtos.ModifierProfilRequest;
import sn.dakarpropre.dto.ProfilDtos.ProfilDto;
import sn.dakarpropre.service.ProfilService;

@RestController
@RequestMapping("/api/profil")
public class ProfilController {

    private final ProfilService profilService;

    public ProfilController(ProfilService profilService) {
        this.profilService = profilService;
    }

    /** GET /api/profil → utilisateur, niveau, rang dans la commune, compteurs */
    @GetMapping
    public ProfilDto profil(@AuthenticationPrincipal Long utilisateurId) {
        return profilService.profil(utilisateurId);
    }

    /** GET /api/profil/classement → top 10 de la commune + ma ligne */
    @GetMapping("/classement")
    public ClassementDto classement(@AuthenticationPrincipal Long utilisateurId) {
        return profilService.classement(utilisateurId);
    }

    /** PUT /api/profil  { prenom, nom, email, communeId } → l'utilisateur à jour */
    @PutMapping
    public UtilisateurDto modifier(@AuthenticationPrincipal Long utilisateurId, @Valid @RequestBody ModifierProfilRequest req) {
        return profilService.modifier(utilisateurId, req);
    }

    /** PUT /api/profil/mot-de-passe  { ancienMotDePasse, nouveauMotDePasse } → 204 */
    @PutMapping("/mot-de-passe")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void changerMotDePasse(@AuthenticationPrincipal Long utilisateurId,
                                  @Valid @RequestBody ChangerMotDePasseRequest req) {
        profilService.changerMotDePasse(utilisateurId, req);
    }

    /** PUT /api/profil/fcm-token  { "token": "..." } → appelé par l'appli au démarrage */
    @PutMapping("/fcm-token")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void fcmToken(@AuthenticationPrincipal Long utilisateurId, @Valid @RequestBody FcmTokenRequest req) {
        profilService.majFcmToken(utilisateurId, req.token());
    }
}
