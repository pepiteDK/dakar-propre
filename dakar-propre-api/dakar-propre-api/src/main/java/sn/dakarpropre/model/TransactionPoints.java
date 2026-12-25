package sn.dakarpropre.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "transactions_points")
public class TransactionPoints {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "citoyen_id", nullable = false)
    private Utilisateur citoyen;

    /** UNIQUE en base : un signalement ne rapporte des points qu'une fois. */
    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "signalement_id", nullable = false, unique = true)
    private Signalement signalement;

    @Column(nullable = false)
    private int points;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    protected TransactionPoints() { }

    public TransactionPoints(Utilisateur citoyen, Signalement signalement, int points) {
        this.citoyen = citoyen;
        this.signalement = signalement;
        this.points = points;
    }

    @PrePersist
    void avantInsertion() {
        if (createdAt == null) createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Utilisateur getCitoyen() { return citoyen; }
    public Signalement getSignalement() { return signalement; }
    public int getPoints() { return points; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
