package sn.dakarpropre.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import sn.dakarpropre.dto.ProfilDtos.CommuneDto;
import sn.dakarpropre.repository.CommuneRepository;

import java.util.List;

@RestController
@RequestMapping("/api/communes")
public class CommuneController {

    private final CommuneRepository communeRepository;

    public CommuneController(CommuneRepository communeRepository) {
        this.communeRepository = communeRepository;
    }

    /** GET /api/communes (public) : la liste déroulante de l'écran Inscription. */
    @GetMapping
    public List<CommuneDto> lister() {
        return communeRepository.findAllByOrderByNomAsc().stream()
                .map(c -> new CommuneDto(c.getId(), c.getNom()))
                .toList();
    }
}
