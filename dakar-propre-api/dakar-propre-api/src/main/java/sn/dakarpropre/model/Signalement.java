package sn.dakarpropre.model;

import jakarta.persistence.*;
import org.hibernate.annotations.Generated;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "signalements")
public class Signalement {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Ex. DP-0042 : générée par PostgreSQL (séquence), relue après l'insertion. */
    @Generated
    @Column(insertable = false, updatable = false, length = 20)
    private String reference;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "citoyen_id", nullable = false)
    private Utilisateur citoyen;

    @Column(length = 250)
    private String description;

    @Enumerated(EnumType.STRING)
    @Column(name = "type_dechet", nullable = false, length = 15)
    private TypeDechet typeDechet;

    /** Position du DÉPÔT, prise au moment du signalement. */
    @Column(nullable = false, precision = 9, scale = 6)
    private BigDecimal latitude;

    @Column(nullable = false, precision = 9, scale = 6)
    private BigDecimal longitude;

    /** Précision GPS en mètres ; null si la position a été placée à la main. */
    @Column(name = "precision_m")
    private Integer precisionM;

    @Enumerated(EnumType.STRING)
    @Column(name = "source_position", nullable = false, length = 10)
    private SourcePosition sourcePosition;

    private String adresse;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "commune_id")
    private Commune commune;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private StatutSignalement statut = StatutSignalement.SIGNALE;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    @PrePersist
    void avantInsertion() {
        LocalDateTime maintenant = LocalDateTime.now();
        if (createdAt == null) createdAt = maintenant;
        updatedAt = maintenant;
    }

    @PreUpdate
    void avantMiseAJour() {
        updatedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public String getReference() { return reference; }
    public Utilisateur getCitoyen() { return citoyen; }
    public void setCitoyen(Utilisateur citoyen) { this.citoyen = citoyen; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public TypeDechet getTypeDechet() { return typeDechet; }
    public void setTypeDechet(TypeDechet typeDechet) { this.typeDechet = typeDechet; }
    public BigDecimal getLatitude() { return latitude; }
    public void setLatitude(BigDecimal latitude) { this.latitude = latitude; }
    public BigDecimal getLongitude() { return longitude; }
    public void setLongitude(BigDecimal longitude) { this.longitude = longitude; }
    public Integer getPrecisionM() { return precisionM; }
    public void setPrecisionM(Integer precisionM) { this.precisionM = precisionM; }
    public SourcePosition getSourcePosition() { return sourcePosition; }
    public void setSourcePosition(SourcePosition sourcePosition) { this.sourcePosition = sourcePosition; }
    public String getAdresse() { return adresse; }
    public void setAdresse(String adresse) { this.adresse = adresse; }
    public Commune getCommune() { return commune; }
    public void setCommune(Commune commune) { this.commune = commune; }
    public StatutSignalement getStatut() { return statut; }
    public void setStatut(StatutSignalement statut) { this.statut = statut; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public LocalDateTime getUpdatedAt() { return updatedAt; }
}
