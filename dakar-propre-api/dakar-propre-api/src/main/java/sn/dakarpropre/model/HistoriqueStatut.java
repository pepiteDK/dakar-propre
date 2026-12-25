package sn.dakarpropre.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "historique_statuts")
public class HistoriqueStatut {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "signalement_id", nullable = false)
    private Signalement signalement;

    /** null pour la toute première ligne (création du signalement). */
    @Enumerated(EnumType.STRING)
    @Column(name = "ancien_statut", length = 10)
    private StatutSignalement ancienStatut;

    @Enumerated(EnumType.STRING)
    @Column(name = "nouveau_statut", nullable = false, length = 10)
    private StatutSignalement nouveauStatut;

    /** Le citoyen à la création, puis l'administrateur qui change le statut. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "modifie_par")
    private Utilisateur modifiePar;

    private String commentaire;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    protected HistoriqueStatut() { }

    public HistoriqueStatut(Signalement signalement, StatutSignalement ancienStatut,
                            StatutSignalement nouveauStatut, Utilisateur modifiePar, String commentaire) {
        this.signalement = signalement;
        this.ancienStatut = ancienStatut;
        this.nouveauStatut = nouveauStatut;
        this.modifiePar = modifiePar;
        this.commentaire = commentaire;
    }

    @PrePersist
    void avantInsertion() {
        if (createdAt == null) createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Signalement getSignalement() { return signalement; }
    public StatutSignalement getAncienStatut() { return ancienStatut; }
    public StatutSignalement getNouveauStatut() { return nouveauStatut; }
    public Utilisateur getModifiePar() { return modifiePar; }
    public String getCommentaire() { return commentaire; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
