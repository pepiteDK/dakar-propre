package sn.dakarpropre.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "notifications")
public class Notification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "destinataire_id", nullable = false)
    private Utilisateur destinataire;

    /** Facultatif : une notification peut ne concerner aucun signalement. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "signalement_id")
    private Signalement signalement;

    @Column(nullable = false, length = 100)
    private String titre;

    @Column(nullable = false)
    private String message;

    @Column(nullable = false)
    private boolean lu = false;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    protected Notification() { }

    public Notification(Utilisateur destinataire, Signalement signalement, String titre, String message) {
        this.destinataire = destinataire;
        this.signalement = signalement;
        this.titre = titre;
        this.message = message;
    }

    @PrePersist
    void avantInsertion() {
        if (createdAt == null) createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Utilisateur getDestinataire() { return destinataire; }
    public Signalement getSignalement() { return signalement; }
    public String getTitre() { return titre; }
    public String getMessage() { return message; }
    public boolean isLu() { return lu; }
    public void setLu(boolean lu) { this.lu = lu; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
