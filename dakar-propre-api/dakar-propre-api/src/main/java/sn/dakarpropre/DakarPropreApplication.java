package sn.dakarpropre;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.autoconfigure.security.servlet.UserDetailsServiceAutoConfiguration;

// L'authentification passe par notre propre JWT : on désactive l'utilisateur « user » créé par défaut
@SpringBootApplication(exclude = UserDetailsServiceAutoConfiguration.class)
public class DakarPropreApplication {

    public static void main(String[] args) {
        SpringApplication.run(DakarPropreApplication.class, args);
    }
}
