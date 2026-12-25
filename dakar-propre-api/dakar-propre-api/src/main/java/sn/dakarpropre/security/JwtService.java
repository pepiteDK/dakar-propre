package sn.dakarpropre.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import sn.dakarpropre.model.Utilisateur;

import javax.crypto.SecretKey;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;

/** Crée et vérifie les jetons JWT. Le jeton contient l'id de l'utilisateur et son rôle. */
@Service
public class JwtService {

    private final SecretKey cle;
    private final long dureeHeures;

    public JwtService(@Value("${app.jwt.secret}") String secretBase64,
                      @Value("${app.jwt.expiration-hours}") long dureeHeures) {
        this.cle = Keys.hmacShaKeyFor(Decoders.BASE64.decode(secretBase64));
        this.dureeHeures = dureeHeures;
    }

    public String generer(Utilisateur utilisateur) {
        Instant maintenant = Instant.now();
        return Jwts.builder()
                .subject(String.valueOf(utilisateur.getId()))
                .claim("role", utilisateur.getRole().name())
                .issuedAt(Date.from(maintenant))
                .expiration(Date.from(maintenant.plus(dureeHeures, ChronoUnit.HOURS)))
                .signWith(cle)
                .compact();
    }

    /** Lève une exception si le jeton est faux, modifié ou expiré. */
    public Claims lire(String jeton) {
        return Jwts.parser()
                .verifyWith(cle)
                .build()
                .parseSignedClaims(jeton)
                .getPayload();
    }
}
