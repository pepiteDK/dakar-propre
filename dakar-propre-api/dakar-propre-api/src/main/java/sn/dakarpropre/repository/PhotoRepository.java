package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import sn.dakarpropre.model.Photo;

import java.util.Collection;
import java.util.List;

public interface PhotoRepository extends JpaRepository<Photo, Long> {

    List<Photo> findBySignalementIdOrderByIdAsc(Long signalementId);

    List<Photo> findBySignalementIdInOrderByIdAsc(Collection<Long> signalementIds);
}
