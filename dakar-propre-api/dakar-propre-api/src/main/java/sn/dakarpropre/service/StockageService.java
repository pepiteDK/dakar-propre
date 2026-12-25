package sn.dakarpropre.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import sn.dakarpropre.exception.ApiException;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Map;
import java.util.UUID;

/** Enregistre les photos sur le disque du serveur et renvoie leur URL publique. */
@Service
public class StockageService {

    private static final Map<String, String> EXTENSIONS = Map.of(
            "image/jpeg", ".jpg",
            "image/png", ".png",
            "image/webp", ".webp");

    private final Path dossierSignalements;

    public StockageService(@Value("${app.uploads.dir}") String dossier) {
        this.dossierSignalements = Path.of(dossier).toAbsolutePath().normalize().resolve("signalements");
        try {
            Files.createDirectories(dossierSignalements);
        } catch (IOException e) {
            throw new UncheckedIOException("Impossible de créer le dossier des photos", e);
        }
    }

    /** @return l'URL relative, ex. /uploads/signalements/3f2a….jpg */
    public String enregistrerPhoto(MultipartFile fichier) {
        if (fichier == null || fichier.isEmpty()) {
            throw ApiException.requeteInvalide("Photo vide.");
        }
        String extension = EXTENSIONS.get(fichier.getContentType());
        if (extension == null || !estUneImage(fichier)) {
            throw ApiException.requeteInvalide("Format de photo non accepté (JPEG, PNG ou WebP).");
        }

        // Nom aléatoire : on n'utilise jamais le nom envoyé par le téléphone
        String nom = UUID.randomUUID() + extension;
        try (InputStream in = fichier.getInputStream()) {
            Files.copy(in, dossierSignalements.resolve(nom), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new UncheckedIOException("Échec de l'enregistrement de la photo", e);
        }
        return "/uploads/signalements/" + nom;
    }

    /** Vérifie les premiers octets du fichier (signature JPEG, PNG ou WebP), pas seulement le type annoncé. */
    private boolean estUneImage(MultipartFile fichier) {
        try (InputStream in = fichier.getInputStream()) {
            byte[] b = in.readNBytes(12);
            if (b.length < 12) return false;
            boolean jpeg = (b[0] & 0xFF) == 0xFF && (b[1] & 0xFF) == 0xD8;
            boolean png = (b[0] & 0xFF) == 0x89 && b[1] == 'P' && b[2] == 'N' && b[3] == 'G';
            boolean webp = b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F'
                    && b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P';
            return jpeg || png || webp;
        } catch (IOException e) {
            return false;
        }
    }
}
