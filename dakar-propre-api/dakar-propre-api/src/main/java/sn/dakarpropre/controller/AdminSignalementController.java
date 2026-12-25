package sn.dakarpropre.controller;

import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import sn.dakarpropre.dto.AdminDtos.*;
import sn.dakarpropre.model.StatutSignalement;
import sn.dakarpropre.service.AdminSignalementService;

import java.util.List;

/** Partie ADMIN : tout /api/admin/** est réservé au rôle ADMIN (voir SecurityConfig). */
@RestController
@RequestMapping("/api/admin")
public class AdminSignalementController {

    private final AdminSignalementService adminService;

    public AdminSignalementController(AdminSignalementService adminService) {
        this.adminService = adminService;
    }

    /** GET /api/admin/tableau-de-bord → compteurs, délai moyen, communes, signalements prioritaires */
    @GetMapping("/tableau-de-bord")
    public TableauDeBordDto tableauDeBord() {
        return adminService.tableauDeBord();
    }

    /** GET /api/admin/signalements?statut=SIGNALE&communeId=16&recherche=marché&page=0&taille=20 */
    @GetMapping("/signalements")
    public PageDto<AdminSignalementResumeDto> lister(
            @RequestParam(required = false) StatutSignalement statut,
            @RequestParam(required = false) Long communeId,
            @RequestParam(required = false) String recherche,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int taille) {
        return adminService.lister(statut, communeId, recherche, page, taille);
    }

    /** GET /api/admin/signalements/carte?inclureNettoyes=false → points pour la carte */
    @GetMapping("/signalements/carte")
    public List<PointCarteDto> carte(@RequestParam(defaultValue = "false") boolean inclureNettoyes) {
        return adminService.carte(inclureNettoyes);
    }

    /** GET /api/admin/signalements/{id} → détail + citoyen */
    @GetMapping("/signalements/{id}")
    public AdminSignalementDetailDto detail(@PathVariable Long id) {
        return adminService.detail(id);
    }

    /** PATCH /api/admin/signalements/{id}/statut  { "statut": "EN_COURS", "commentaire": "…" } */
    @PatchMapping("/signalements/{id}/statut")
    public AdminSignalementDetailDto changerStatut(@AuthenticationPrincipal Long adminId,
                                                   @PathVariable Long id,
                                                   @Valid @RequestBody ChangerStatutRequest req) {
        return adminService.changerStatut(adminId, id, req);
    }
}
