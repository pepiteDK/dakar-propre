package sn.dakarpropre.model;

public enum StatutSignalement {
    SIGNALE,
    EN_COURS,
    NETTOYE,
    /** Faux signalement écarté par l'administrateur (motif obligatoire). État final. */
    REJETE
}
