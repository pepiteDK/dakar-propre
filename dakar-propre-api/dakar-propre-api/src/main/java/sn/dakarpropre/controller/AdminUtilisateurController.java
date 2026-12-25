package sn.dakarpropre.controller;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import sn.dakarpropre.dto.AdminDtos.ActiverCompteRequest;
import sn.dakarpropre.dto.AdminDtos.AdminCitoyenDto;
import sn.dakarpropre.dto.AdminDtos.CreerAdminRequest;
import sn.dakarpropre.dto.AdminDtos.PageDto;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.service.AdminUtilisateurService;

@RestController
@RequestMapping("/api/admin")
public class AdminUtilisateurController {

    private final AdminUtilisateurService adminUtilisateurService;

    public AdminUtilisateurController(AdminUtilisateurService adminUtilisateurService) {
        this.adminUtilisateurService = adminUtilisateurService;
    }

    /** GET /api/admin/citoyens?recherche=awa&page=0&taille=20 */
    @GetMapping("/citoyens")
    public PageDto<AdminCitoyenDto> citoyens(@RequestParam(required = false) String recherche,
                                             @RequestParam(defaultValue = "0") int page,
                                             @RequestParam(defaultValue = "20") int taille) {
        return adminUtilisateurService.citoyens(recherche, page, taille);
    }

    /** PATCH /api/admin/utilisateurs/{id}/actif  { "actif": false } */
    @PatchMapping("/utilisateurs/{id}/actif")
    public UtilisateurDto activer(@AuthenticationPrincipal Long adminId, @PathVariable Long id,
                                  @Valid @RequestBody ActiverCompteRequest req) {
        return adminUtilisateurService.activer(adminId, id, req.actif());
    }

    /** POST /api/admin/administrateurs → crée un compte ADMIN (impossible depuis l'inscription publique) */
    @PostMapping("/administrateurs")
    @ResponseStatus(HttpStatus.CREATED)
    public UtilisateurDto creerAdmin(@Valid @RequestBody CreerAdminRequest req) {
        return adminUtilisateurService.creerAdmin(req);
    }
}
