package sn.dakarpropre.exception;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.validation.BindException;
import org.springframework.validation.FieldError;
import org.springframework.web.ErrorResponse;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.support.MissingServletRequestPartException;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Transforme toutes les erreurs en JSON lisible par l'appli Flutter :
 * { "status": 400, "message": "...", "erreurs": { "champ": "..." }, "date": "..." }
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<Map<String, Object>> metier(ApiException e) {
        return corps(e.getStatus(), e.getMessage(), null);
    }

    /** Champs invalides (@Valid sur un JSON ou un formulaire multipart). */
    @ExceptionHandler(BindException.class)
    public ResponseEntity<Map<String, Object>> validation(BindException e) {
        Map<String, String> erreurs = new LinkedHashMap<>();
        for (FieldError fe : e.getBindingResult().getFieldErrors()) {
            erreurs.putIfAbsent(fe.getField(), fe.getDefaultMessage() != null ? fe.getDefaultMessage() : "valeur invalide");
        }
        return corps(HttpStatus.BAD_REQUEST, "Certains champs sont invalides.", erreurs);
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<Map<String, Object>> jsonIllisible(HttpMessageNotReadableException e) {
        return corps(HttpStatus.BAD_REQUEST, "Requête mal formée (JSON ou valeur inconnue).", null);
    }

    @ExceptionHandler(MissingServletRequestPartException.class)
    public ResponseEntity<Map<String, Object>> partieManquante(MissingServletRequestPartException e) {
        return corps(HttpStatus.BAD_REQUEST, "Élément manquant : " + e.getRequestPartName(), null);
    }

    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<Map<String, Object>> tropGros(MaxUploadSizeExceededException e) {
        return corps(HttpStatus.PAYLOAD_TOO_LARGE, "Photo trop lourde (5 Mo maximum).", null);
    }

    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<Map<String, Object>> contrainte(DataIntegrityViolationException e) {
        log.warn("Contrainte de base de données violée : {}", e.getMostSpecificCause().getMessage());
        return corps(HttpStatus.CONFLICT, "Opération refusée par la base de données (donnée en double ou invalide).", null);
    }

    /** Ex. ?statut=FINI alors que seuls SIGNALE, EN_COURS, NETTOYE existent. */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<Map<String, Object>> mauvaisType(MethodArgumentTypeMismatchException e) {
        return corps(HttpStatus.BAD_REQUEST, "Valeur invalide pour « " + e.getName() + " ».", null);
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<Map<String, Object>> inattendue(Exception e) {
        // Erreurs standard de Spring (404 route inconnue, 405 mauvaise méthode…) : on garde leur code
        if (e instanceof ErrorResponse er) {
            HttpStatus status = HttpStatus.valueOf(er.getStatusCode().value());
            return corps(status, status.getReasonPhrase(), null);
        }
        log.error("Erreur inattendue", e);
        return corps(HttpStatus.INTERNAL_SERVER_ERROR, "Erreur interne du serveur.", null);
    }

    private ResponseEntity<Map<String, Object>> corps(HttpStatus status, String message, Map<String, String> erreurs) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("status", status.value());
        body.put("message", message);
        if (erreurs != null && !erreurs.isEmpty()) body.put("erreurs", erreurs);
        body.put("date", LocalDateTime.now().toString());
        return ResponseEntity.status(status).body(body);
    }
}
