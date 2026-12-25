package sn.dakarpropre.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.dto.ProfilDtos.NotificationDto;
import sn.dakarpropre.dto.ProfilDtos.NotificationsDto;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.Notification;
import sn.dakarpropre.model.Signalement;
import sn.dakarpropre.model.Utilisateur;
import sn.dakarpropre.repository.NotificationRepository;

import java.util.List;

@Service
public class NotificationService {

    private static final Logger log = LoggerFactory.getLogger(NotificationService.class);

    private final NotificationRepository notificationRepository;

    public NotificationService(NotificationRepository notificationRepository) {
        this.notificationRepository = notificationRepository;
    }

    /**
     * Enregistre la notification (affichée dans l'écran « Alertes »).
     * L'envoi push Firebase (FCM) se branchera ici plus tard, grâce à destinataire.getFcmToken().
     */
    @Transactional
    public void notifier(Utilisateur destinataire, Signalement signalement, String titre, String message) {
        notificationRepository.save(new Notification(destinataire, signalement, titre, message));
        if (destinataire.getFcmToken() != null) {
            log.debug("Push FCM à envoyer à l'utilisateur {} : {}", destinataire.getId(), titre);
        }
    }

    @Transactional(readOnly = true)
    public NotificationsDto lister(Long utilisateurId) {
        List<NotificationDto> liste = notificationRepository
                .findByDestinataireIdOrderByCreatedAtDescIdDesc(utilisateurId).stream()
                .map(n -> new NotificationDto(
                        n.getId(), n.getTitre(), n.getMessage(), n.isLu(),
                        n.getSignalement() != null ? n.getSignalement().getId() : null,
                        n.getCreatedAt()))
                .toList();
        return new NotificationsDto(notificationRepository.countByDestinataireIdAndLuFalse(utilisateurId), liste);
    }

    @Transactional(readOnly = true)
    public long nombreNonLues(Long utilisateurId) {
        return notificationRepository.countByDestinataireIdAndLuFalse(utilisateurId);
    }

    @Transactional
    public void marquerLue(Long utilisateurId, Long notificationId) {
        Notification n = notificationRepository.findByIdAndDestinataireId(notificationId, utilisateurId)
                .orElseThrow(() -> ApiException.introuvable("Notification introuvable."));
        n.setLu(true);
    }

    @Transactional
    public int marquerToutesLues(Long utilisateurId) {
        return notificationRepository.marquerToutesLues(utilisateurId);
    }
}
