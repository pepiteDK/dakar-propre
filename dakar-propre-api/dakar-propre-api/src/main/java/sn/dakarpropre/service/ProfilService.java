package sn.dakarpropre.service;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.dto.ProfilDtos.ChangerMotDePasseRequest;
import sn.dakarpropre.dto.ProfilDtos.ClassementDto;
import sn.dakarpropre.dto.ProfilDtos.EntreeClassement;
import sn.dakarpropre.dto.ProfilDtos.ModifierProfilRequest;
import sn.dakarpropre.dto.ProfilDtos.ProfilDto;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.Commune;
import sn.dakarpropre.model.Role;
import sn.dakarpropre.model.Utilisateur;
import sn.dakarpropre.repository.CommuneRepository;
import sn.dakarpropre.repository.UtilisateurRepository;

import java.util.ArrayList;
import java.util.List;

@Service
public class ProfilService {

    /** Niveaux calculés à partir des points (rien n'est stocké en base). */
    private static final int SEUIL_SENTINELLE = 50;
    private static final int SEUIL_GARDIEN = 200;

    private final UtilisateurRepository utilisateurRepository;
    private final SignalementService signalementService;
    private final CommuneRepository communeRepository;
    private final PasswordEncoder passwordEncoder;

    public ProfilService(UtilisateurRepository utilisateurRepository, SignalementService signalementService,
                         CommuneRepository communeRepository, PasswordEncoder passwordEncoder) {
        this.utilisateurRepository = utilisateurRepository;
        this.signalementService = signalementService;
        this.communeRepository = communeRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional(readOnly = true)
    public ProfilDto profil(Long utilisateurId) {
        Utilisateur u = charger(utilisateurId);
        int p = u.getPoints();

        String niveau;
        String prochain;
        Integer manque;
        if (p >= SEUIL_GARDIEN) {
            niveau = "Gardien de quartier"; prochain = null; manque = null;
        } else if (p >= SEUIL_SENTINELLE) {
            niveau = "Sentinelle"; prochain = "Gardien de quartier"; manque = SEUIL_GARDIEN - p;
        } else {
            niveau = "Débutant"; prochain = "Sentinelle"; manque = SEUIL_SENTINELLE - p;
        }

        Long rang = null;
        if (u.getRole() == Role.CITOYEN && u.getCommune() != null) {
            rang = utilisateurRepository.countByCommuneIdAndRoleAndActifTrueAndPointsGreaterThan(
                    u.getCommune().getId(), Role.CITOYEN, p) + 1;
        }

        return new ProfilDto(UtilisateurDto.de(u), niveau, prochain, manque, rang,
                signalementService.statistiques(utilisateurId));
    }

    /** Top 10 de la commune de l'utilisateur, plus sa propre ligne s'il n'y figure pas. */
    @Transactional(readOnly = true)
    public ClassementDto classement(Long utilisateurId) {
        Utilisateur moi = charger(utilisateurId);
        if (moi.getCommune() == null) {
            throw ApiException.requeteInvalide("Choisis ta commune dans ton profil pour voir le classement.");
        }
        Long communeId = moi.getCommune().getId();

        List<Utilisateur> top = utilisateurRepository
                .findTop10ByCommuneIdAndRoleAndActifTrueOrderByPointsDesc(communeId, Role.CITOYEN);

        List<EntreeClassement> lignes = new ArrayList<>();
        for (Utilisateur u : top) {
            // Rang « sportif » : deux citoyens à égalité de points ont le même rang
            long rang = utilisateurRepository.countByCommuneIdAndRoleAndActifTrueAndPointsGreaterThan(
                    communeId, Role.CITOYEN, u.getPoints()) + 1;
            lignes.add(new EntreeClassement(rang, nomAffiche(u), u.getPoints(), u.getId().equals(moi.getId())));
        }

        long monRang = utilisateurRepository.countByCommuneIdAndRoleAndActifTrueAndPointsGreaterThan(
                communeId, Role.CITOYEN, moi.getPoints()) + 1;
        EntreeClassement maLigne = new EntreeClassement(monRang, nomAffiche(moi), moi.getPoints(), true);

        return new ClassementDto(moi.getCommune().getNom(), lignes, maLigne);
    }

    /** Modifie prénom, nom, e-mail et commune. Renvoie l'utilisateur à jour. */
    @Transactional
    public UtilisateurDto modifier(Long utilisateurId, ModifierProfilRequest req) {
        Utilisateur u = charger(utilisateurId);

        String email = (req.email() == null || req.email().isBlank()) ? null : req.email().trim().toLowerCase();
        if (email != null && utilisateurRepository.existsByEmailIgnoreCaseAndIdNot(email, utilisateurId)) {
            throw ApiException.conflit("Cet e-mail est déjà utilisé par un autre compte.");
        }

        Commune commune = null;
        if (req.communeId() != null) {
            commune = communeRepository.findById(req.communeId())
                    .orElseThrow(() -> ApiException.requeteInvalide("Commune inconnue."));
        }

        u.setPrenom(req.prenom().trim());
        u.setNom(req.nom().trim());
        u.setEmail(email);
        u.setCommune(commune);
        return UtilisateurDto.de(u);
    }

    /**
     * Change le mot de passe en vérifiant l'ancien.
     * Mauvais ancien mot de passe → 400 (et pas 401, sinon l'appli croirait la session expirée).
     */
    @Transactional
    public void changerMotDePasse(Long utilisateurId, ChangerMotDePasseRequest req) {
        Utilisateur u = charger(utilisateurId);
        if (!passwordEncoder.matches(req.ancienMotDePasse(), u.getMotDePasse())) {
            throw ApiException.requeteInvalide("Le mot de passe actuel est incorrect.");
        }
        if (passwordEncoder.matches(req.nouveauMotDePasse(), u.getMotDePasse())) {
            throw ApiException.requeteInvalide("Le nouveau mot de passe doit être différent de l'actuel.");
        }
        u.setMotDePasse(passwordEncoder.encode(req.nouveauMotDePasse()));
    }

    /** Jeton Firebase du téléphone, pour les notifications push. */
    @Transactional
    public void majFcmToken(Long utilisateurId, String token) {
        charger(utilisateurId).setFcmToken(token);
    }

    private Utilisateur charger(Long id) {
        return utilisateurRepository.findById(id)
                .orElseThrow(() -> ApiException.introuvable("Utilisateur introuvable."));
    }

    /** « Moussa F. » : on n'affiche pas le nom complet des autres citoyens. */
    private static String nomAffiche(Utilisateur u) {
        return u.getPrenom() + " " + u.getNom().charAt(0) + ".";
    }
}
