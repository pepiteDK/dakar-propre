package sn.dakarpropre.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.multipart.MultipartFile;
import sn.dakarpropre.exception.ApiException;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Map;
import java.util.UUID;

/**
 * Enregistre les photos des signalements et renvoie leur URL.
 *
 *  - Sur ton PC (CLOUDINARY_URL vide)  : dossier uploads/ → URL relative /uploads/signalements/xxx.jpg
 *  - En ligne  (CLOUDINARY_URL rempli) : Cloudinary      → URL complète https://res.cloudinary.com/...
 *
 * Pourquoi Cloudinary en ligne ? Le disque du serveur gratuit Render est effacé à chaque
 * redémarrage : les photos y seraient perdues.
 */
@Service
public class StockageService {

    private static final Logger log = LoggerFactory.getLogger(StockageService.class);

    private static final Map<String, String> EXTENSIONS = Map.of(
            "image/jpeg", ".jpg",
            "image/png", ".png",
            "image/webp", ".webp");

    private static final String DOSSIER_CLOUDINARY = "dakar-propre/signalements";

    private final Path dossierSignalements;

    // Identifiants Cloudinary, lus depuis CLOUDINARY_URL = cloudinary://CLE:SECRET@NOM_DU_CLOUD
    private final String cloudName;
    private final String apiKey;
    private final String apiSecret;
    private final RestClient restClient = RestClient.create();

    public StockageService(@Value("${app.uploads.dir}") String dossier,
                           @Value("${app.cloudinary.url:}") String cloudinaryUrl) {
        this.dossierSignalements = Path.of(dossier).toAbsolutePath().normalize().resolve("signalements");

        if (cloudinaryUrl != null && !cloudinaryUrl.isBlank()) {
            URI uri = URI.create(cloudinaryUrl.trim());
            String[] cleSecret = uri.getUserInfo() == null ? new String[0] : uri.getUserInfo().split(":", 2);
            if (!"cloudinary".equals(uri.getScheme()) || cleSecret.length != 2 || uri.getHost() == null) {
                throw new IllegalStateException("CLOUDINARY_URL doit avoir la forme cloudinary://CLE:SECRET@NOM_DU_CLOUD");
            }
            this.apiKey = cleSecret[0];
            this.apiSecret = cleSecret[1];
            this.cloudName = uri.getHost();
            log.info("Photos enregistrées sur Cloudinary (cloud « {} »)", cloudName);
        } else {
            this.apiKey = null;
            this.apiSecret = null;
            this.cloudName = null;
            try {
                Files.createDirectories(dossierSignalements);
            } catch (IOException e) {
                throw new UncheckedIOException("Impossible de créer le dossier des photos", e);
            }
            log.info("Photos enregistrées sur le disque : {}", dossierSignalements);
        }
    }

    /** @return l'URL de la photo (relative en local, complète sur Cloudinary) */
    public String enregistrerPhoto(MultipartFile fichier) {
        if (fichier == null || fichier.isEmpty()) {
            throw ApiException.requeteInvalide("Photo vide.");
        }
        String extension = EXTENSIONS.get(fichier.getContentType());
        if (extension == null || !estUneImage(fichier)) {
            throw ApiException.requeteInvalide("Format de photo non accepté (JPEG, PNG ou WebP).");
        }

        // Nom aléatoire : on n'utilise jamais le nom envoyé par le téléphone
        String nom = UUID.randomUUID().toString();
        return cloudName != null ? envoyerSurCloudinary(fichier, nom) : enregistrerSurDisque(fichier, nom + extension);
    }

    private String enregistrerSurDisque(MultipartFile fichier, String nomFichier) {
        try (InputStream in = fichier.getInputStream()) {
            Files.copy(in, dossierSignalements.resolve(nomFichier), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new UncheckedIOException("Échec de l'enregistrement de la photo", e);
        }
        return "/uploads/signalements/" + nomFichier;
    }

    /**
     * Envoi « signé » à l'API d'upload de Cloudinary.
     * La signature = SHA-1 des paramètres triés + le secret : le secret ne voyage jamais.
     */
    private String envoyerSurCloudinary(MultipartFile fichier, String nom) {
        long timestamp = System.currentTimeMillis() / 1000;
        // Paramètres signés, triés par ordre alphabétique
        String aSigner = "folder=" + DOSSIER_CLOUDINARY + "&public_id=" + nom + "&timestamp=" + timestamp;

        try {
            byte[] octets = fichier.getBytes();
            MultiValueMap<String, Object> corps = new LinkedMultiValueMap<>();
            corps.add("file", new ByteArrayResource(octets) {
                @Override
                public String getFilename() {
                    return nom;
                }
            });
            corps.add("api_key", apiKey);
            corps.add("timestamp", String.valueOf(timestamp));
            corps.add("folder", DOSSIER_CLOUDINARY);
            corps.add("public_id", nom);
            corps.add("signature", sha1(aSigner + apiSecret));

            @SuppressWarnings("unchecked")
            Map<String, Object> reponse = restClient.post()
                    .uri("https://api.cloudinary.com/v1_1/{cloud}/image/upload", cloudName)
                    .contentType(MediaType.MULTIPART_FORM_DATA)
                    .body(corps)
                    .retrieve()
                    .body(Map.class);

            Object url = reponse == null ? null : reponse.get("secure_url");
            if (url == null) {
                throw new IllegalStateException("Réponse Cloudinary sans secure_url");
            }
            return url.toString();
        } catch (IOException | RestClientException | IllegalStateException e) {
            log.error("Échec de l'envoi de la photo sur Cloudinary", e);
            throw new UncheckedIOException(new IOException("Échec de l'enregistrement de la photo", e));
        }
    }

    private static String sha1(String texte) {
        try {
            byte[] h = MessageDigest.getInstance("SHA-1").digest(texte.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(h);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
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
