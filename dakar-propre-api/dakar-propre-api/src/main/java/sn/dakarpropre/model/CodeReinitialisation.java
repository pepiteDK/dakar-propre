package sn.dakarpropre.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

/** Un code « mot de passe oublié » envoyé par SMS. */
@Entity
@Table(name = "codes_reinitialisation")
public class CodeReinitialisation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "utilisateur_id", nullable = false)
    private Utilisateur utilisateur;

    /** Le code à 6 chiffres haché en BCrypt : même la base ne connaît pas le code. */
    @Column(name = "code_hash", nullable = false)
    private String codeHash;

    /** Remis à l'appli une fois le bon code saisi ; sert à l'étape « nouveau mot de passe ». */
    @Column(length = 64, unique = true)
    private String jeton;

    @Column(nullable = false)
    private int tentatives = 0;

    @Column(name = "expire_le", nullable = false)
    private LocalDateTime expireLe;

    @Column(nullable = false)
    private boolean utilise = false;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    protected CodeReinitialisation() { }

    public CodeReinitialisation(Utilisateur utilisateur, String codeHash, LocalDateTime expireLe) {
        this.utilisateur = utilisateur;
        this.codeHash = codeHash;
        this.expireLe = expireLe;
    }

    @PrePersist
    void avantInsertion() {
        if (createdAt == null) createdAt = LocalDateTime.now();
    }

    public boolean estExpire() {
        return LocalDateTime.now().isAfter(expireLe);
    }

    public Long getId() { return id; }
    public Utilisateur getUtilisateur() { return utilisateur; }
    public String getCodeHash() { return codeHash; }
    public String getJeton() { return jeton; }
    public void setJeton(String jeton) { this.jeton = jeton; }
    public int getTentatives() { return tentatives; }
    public void setTentatives(int tentatives) { this.tentatives = tentatives; }
    public LocalDateTime getExpireLe() { return expireLe; }
    public void setExpireLe(LocalDateTime expireLe) { this.expireLe = expireLe; }
    public boolean isUtilise() { return utilise; }
    public void setUtilise(boolean utilise) { this.utilise = utilise; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
