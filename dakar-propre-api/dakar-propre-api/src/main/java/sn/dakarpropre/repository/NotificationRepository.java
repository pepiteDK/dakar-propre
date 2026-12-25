package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import sn.dakarpropre.model.Notification;

import java.util.List;
import java.util.Optional;

public interface NotificationRepository extends JpaRepository<Notification, Long> {

    List<Notification> findByDestinataireIdOrderByCreatedAtDescIdDesc(Long destinataireId);

    long countByDestinataireIdAndLuFalse(Long destinataireId);

    Optional<Notification> findByIdAndDestinataireId(Long id, Long destinataireId);

    @Modifying
    @Query("update Notification n set n.lu = true where n.destinataire.id = :id and n.lu = false")
    int marquerToutesLues(@Param("id") Long destinataireId);
}
