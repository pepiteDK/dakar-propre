package sn.dakarpropre.service;

/**
 * Envoi de SMS. Une interface = on peut changer de fournisseur sans toucher au reste du code.
 * Aujourd'hui : ConsoleSmsService (le SMS s'affiche dans la console d'IntelliJ).
 * Plus tard  : une classe OrangeSmsService ou TwilioSmsService qui implémente la même méthode.
 */
public interface SmsService {

    /** @param telephone numéro sénégalais à 9 chiffres, ex. 771234567 */
    void envoyer(String telephone, String message);
}
