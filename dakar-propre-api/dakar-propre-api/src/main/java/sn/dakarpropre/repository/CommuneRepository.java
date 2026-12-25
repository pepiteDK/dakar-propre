package sn.dakarpropre.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import sn.dakarpropre.model.Commune;

import java.util.List;

public interface CommuneRepository extends JpaRepository<Commune, Long> {

    List<Commune> findAllByOrderByNomAsc();
}
