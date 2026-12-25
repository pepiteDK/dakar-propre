package sn.dakarpropre.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;
import sn.dakarpropre.repository.UtilisateurRepository;

import java.io.IOException;
import java.util.List;

/**
 * Lit l'en-tête « Authorization: Bearer <jeton> » de chaque requête.
 * Si le jeton est valide et le compte actif, l'utilisateur est authentifié :
 * son id devient le « principal » (récupéré avec @AuthenticationPrincipal Long id)
 * et son rôle devient ROLE_CITOYEN ou ROLE_ADMIN.
 */
public class JwtAuthFilter extends OncePerRequestFilter {

    private final JwtService jwtService;
    private final UtilisateurRepository utilisateurRepository;

    public JwtAuthFilter(JwtService jwtService, UtilisateurRepository utilisateurRepository) {
        this.jwtService = jwtService;
        this.utilisateurRepository = utilisateurRepository;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {

        String entete = request.getHeader("Authorization");
        if (entete != null && entete.startsWith("Bearer ")) {
            try {
                Claims claims = jwtService.lire(entete.substring(7));
                Long id = Long.valueOf(claims.getSubject());

                // Le rôle est relu en base : un compte désactivé ou rétrogradé perd l'accès tout de suite
                utilisateurRepository.findById(id)
                        .filter(u -> u.isActif())
                        .ifPresent(u -> {
                            var auth = new UsernamePasswordAuthenticationToken(
                                    u.getId(), null,
                                    List.of(new SimpleGrantedAuthority("ROLE_" + u.getRole().name())));
                            SecurityContextHolder.getContext().setAuthentication(auth);
                        });
            } catch (JwtException | IllegalArgumentException e) {
                // Jeton invalide ou expiré : on continue sans authentification → 401 si la route est protégée
                SecurityContextHolder.clearContext();
            }
        }
        chain.doFilter(request, response);
    }
}
