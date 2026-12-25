package sn.dakarpropre.service;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import sn.dakarpropre.dto.AdminDtos.AdminCitoyenDto;
import sn.dakarpropre.dto.AdminDtos.CreerAdminRequest;
import sn.dakarpropre.dto.AdminDtos.PageDto;
import sn.dakarpropre.dto.AuthDtos.UtilisateurDto;
import sn.dakarpropre.exception.ApiException;
import sn.dakarpropre.model.Role;
import sn.dakarpropre.model.Utilisateur;
import sn.dakarpropre.repository.SignalementRepository;
import sn.dakarpropre.repository.UtilisateurRepository;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Gestion des comptes par l'administrateur. */
@Service
public class AdminUtilisateurService {

    private final UtilisateurRepository utilisateurRepository;
    private final SignalementRepository signalementRepository;
    private final PasswordEncoder passwordEncoder;

    public AdminUtilisateurService(UtilisateurRepository utilisateurRepository,
                                   SignalementRepository signalementRepository,
                                   PasswordEncoder passwordEncoder) {
        this.utilisateurRepository = utilisateurRepository;
        this.signalementRepository = signalementRepository;
        this.passwordEncoder = passwordEncoder;
    }

    /** Liste des citoyens, triés par points, avec leur nombre de signalements. */
    @Transactional(readOnly = true)
    public PageDto<AdminCitoyenDto> citoyens(String recherche, int page, int taille) {
        String motif = (recherche == null || recherche.isBlank()) ? "%" : "%" + recherche.trim().toLowerCase() + "%";
        Page<Utilisateur> resultat = utilisateurRepository.rechercher(Role.CITOYEN, motif,
                PageRequest.of(Math.max(page, 0), Math.min(Math.max(taille, 1), 100),
                        Sort.by(Sort.Direction.DESC, "points")));

        List<Long> ids = resultat.getContent().stream().map(Utilisateur::getId).toList();
        Map<Long, Long> nbSignalements = new HashMap<>();
        if (!ids.isEmpty()) {
            for (Object[] l : signalementRepository.compterParCitoyen(ids)) {
                nbSignalements.put((Long) l[0], (Long) l[1]);
            }
        }

        List<AdminCitoyenDto> contenu = resultat.getContent().stream().map(u -> new AdminCitoyenDto(
                u.getId(), u.getPrenom(), u.getNom(), u.getTelephone(), u.getEmail(),
                u.getCommune() != null ? u.getCommune().getNom() : null,
                u.getPoints(), u.isActif(),
                nbSignalements.getOrDefault(u.getId(), 0L),
                u.getCreatedAt())).toList();

        return PageDto.de(resultat, contenu);
    }

    /** Désactiver un compte (ex. faux signalements) : le jeton de la personne ne marche plus aussitôt. */
    @Transactional
    public UtilisateurDto activer(Long adminId, Long utilisateurId, boolean actif) {
        if (adminId.equals(utilisateurId)) {
            throw ApiException.requeteInvalide("Tu ne peux pas désactiver ton propre compte.");
        }
        Utilisateur u = utilisateurRepository.findById(utilisateurId)
                .orElseThrow(() -> ApiException.introuvable("Utilisateur introuvable."));
        u.setActif(actif);
        return UtilisateurDto.de(u);
    }

    /** Seul un admin peut créer un autre admin. */
    @Transactional
    public UtilisateurDto creerAdmin(CreerAdminRequest req) {
        String telephone = AuthService.normaliserTelephone(req.telephone());
        if (utilisateurRepository.existsByTelephone(telephone)) {
            throw ApiException.conflit("Ce numéro de téléphone a déjà un compte.");
        }
        String email = (req.email() == null || req.email().isBlank()) ? null : req.email().trim().toLowerCase();
        if (email != null && utilisateurRepository.existsByEmailIgnoreCase(email)) {
            throw ApiException.conflit("Cet e-mail est déjà utilisé.");
        }

        Utilisateur admin = new Utilisateur();
        admin.setPrenom(req.prenom().trim());
        admin.setNom(req.nom().trim());
        admin.setTelephone(telephone);
        admin.setEmail(email);
        admin.setMotDePasse(passwordEncoder.encode(req.motDePasse()));
        admin.setRole(Role.ADMIN);
        utilisateurRepository.save(admin);
        return UtilisateurDto.de(admin);
    }
}
