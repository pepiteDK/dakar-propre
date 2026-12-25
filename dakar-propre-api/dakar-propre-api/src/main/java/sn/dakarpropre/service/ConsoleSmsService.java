package sn.dakarpropre.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * SMS SIMULÉ pour le développement et l'examen : le message est écrit dans la console du backend.
 * Pour de vrais SMS, remplace cette classe par une implémentation qui appelle un fournisseur
 * (API SMS d'Orange, Twilio…), avec ses identifiants dans des variables d'environnement.
 */
@Service
public class ConsoleSmsService implements SmsService {

    private static final Logger log = LoggerFactory.getLogger(ConsoleSmsService.class);

    @Override
    public void envoyer(String telephone, String message) {
        log.info("""

                ┌──────────────── SMS SIMULÉ ────────────────
                │ À       : +221 {}
                │ Message : {}
                └────────────────────────────────────────────""", telephone, message);
    }
}
