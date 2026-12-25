package sn.dakarpropre.controller;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import sn.dakarpropre.dto.ProfilDtos.NotificationsDto;
import sn.dakarpropre.service.NotificationService;

import java.util.Map;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    /** GET /api/notifications → { nonLues, notifications: [...] } */
    @GetMapping
    public NotificationsDto lister(@AuthenticationPrincipal Long utilisateurId) {
        return notificationService.lister(utilisateurId);
    }

    /** GET /api/notifications/non-lues → { nonLues: 2 } (pastille sur l'icône Alertes) */
    @GetMapping("/non-lues")
    public Map<String, Long> nonLues(@AuthenticationPrincipal Long utilisateurId) {
        return Map.of("nonLues", notificationService.nombreNonLues(utilisateurId));
    }

    /** PATCH /api/notifications/{id}/lue */
    @PatchMapping("/{id}/lue")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void marquerLue(@AuthenticationPrincipal Long utilisateurId, @PathVariable Long id) {
        notificationService.marquerLue(utilisateurId, id);
    }

    /** PATCH /api/notifications/tout-lire  (bouton « Tout marquer lu ») */
    @PatchMapping("/tout-lire")
    public Map<String, Integer> toutLire(@AuthenticationPrincipal Long utilisateurId) {
        return Map.of("modifiees", notificationService.marquerToutesLues(utilisateurId));
    }
}
