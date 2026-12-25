package sn.dakarpropre.security;

import jakarta.servlet.http.HttpServletResponse;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import sn.dakarpropre.repository.UtilisateurRepository;

import java.io.IOException;
import java.util.List;

@Configuration
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filtres(HttpSecurity http, JwtService jwtService,
                                       UtilisateurRepository utilisateurRepository) throws Exception {
        http
            .cors(Customizer.withDefaults())                    // voir sourceCors() plus bas
            .csrf(csrf -> csrf.disable())                       // API sans cookies : pas de CSRF
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                // Public
                .requestMatchers("/api/auth/**", "/error").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/communes", "/uploads/**").permitAll()
                // Administrateur uniquement (partie 2)
                .requestMatchers("/api/admin/**").hasRole("ADMIN")
                // Citoyen uniquement
                .requestMatchers("/api/signalements", "/api/signalements/**").hasRole("CITOYEN")
                // Tout le reste : il faut être connecté (citoyen ou admin)
                .anyRequest().authenticated())
            .exceptionHandling(e -> e
                .authenticationEntryPoint((req, res, ex) ->
                        erreurJson(res, 401, "Connexion requise ou jeton expiré."))
                .accessDeniedHandler((req, res, ex) ->
                        erreurJson(res, 403, "Accès refusé pour votre rôle.")))
            .addFilterBefore(new JwtAuthFilter(jwtService, utilisateurRepository),
                    UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    /**
     * CORS : un navigateur refuse qu'une page (ex. http://localhost:50528, l'appli Flutter web)
     * appelle une autre adresse (http://localhost:8080) si le serveur ne l'autorise pas.
     * On autorise uniquement localhost, pour les tests. L'appli Android, elle, n'est pas concernée.
     */
    @Bean
    public CorsConfigurationSource sourceCors() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(List.of("http://localhost:*", "http://127.0.0.1:*"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    private static void erreurJson(HttpServletResponse res, int status, String message) throws IOException {
        res.setStatus(status);
        res.setContentType("application/json;charset=UTF-8");
        res.getWriter().write("{\"status\":" + status + ",\"message\":\"" + message + "\"}");
    }
}
