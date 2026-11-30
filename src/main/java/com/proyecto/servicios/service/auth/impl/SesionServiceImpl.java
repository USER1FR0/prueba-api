package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.SesionActiva;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.repositories.auth.SesionActivaRepository;
import com.proyecto.servicios.service.auth.SesionService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

/**
 * Exclusividad de sesion respaldada por el servidor: una sesion activa por usuario.
 * Al iniciar con una sesion ya activa, exige confirmacion (forzar) antes de desplazarla.
 */
@Service
@Slf4j
public class SesionServiceImpl implements SesionService {

    private final SesionActivaRepository repository;

    public SesionServiceImpl(SesionActivaRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional
    public String iniciar(String correo, boolean forzar) {
        Optional<SesionActiva> actual = repository.findByCorreo(correo);
        if (actual.isPresent() && !forzar) {
            throw new ConflictoException(
                    "Ya existe una sesion activa para este usuario. Cierre la sesion anterior para continuar.");
        }
        String jti = UUID.randomUUID().toString();
        SesionActiva sesion = actual.orElseGet(SesionActiva::new);
        sesion.setCorreo(correo);
        sesion.setJti(jti);
        sesion.setFechaInicio(LocalDateTime.now());
        repository.save(sesion);
        log.info("Sesion iniciada para {}{}", correo, actual.isPresent() ? " (desplazo la anterior)" : "");
        return jti;
    }

    @Override
    @Transactional(readOnly = true)
    public boolean esActiva(String correo, String jti) {
        return repository.findByCorreo(correo)
                .map(s -> s.getJti().equals(jti))
                .orElse(false);
    }

    @Override
    @Transactional
    public void cerrar(String correo) {
        repository.deleteByCorreo(correo);
        log.info("Sesion cerrada para {}", correo);
    }
}
