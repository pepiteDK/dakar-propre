package sn.dakarpropre.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.file.Path;

/** Sert les photos enregistrées : GET /uploads/signalements/xxx.jpg */
@Configuration
public class WebConfig implements WebMvcConfigurer {

    private final Path dossierUploads;

    public WebConfig(@Value("${app.uploads.dir}") String dossier) {
        this.dossierUploads = Path.of(dossier).toAbsolutePath().normalize();
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        String emplacement = dossierUploads.toUri().toString();
        if (!emplacement.endsWith("/")) emplacement += "/";   // obligatoire pour un dossier
        registry.addResourceHandler("/uploads/**")
                .addResourceLocations(emplacement);
    }
}
