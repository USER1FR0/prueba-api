package com.proyecto.servicios.repositories.auth;

import com.proyecto.servicios.entity.auth.SesionActiva;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface SesionActivaRepository extends JpaRepository<SesionActiva, Long> {

    Optional<SesionActiva> findByCorreo(String correo);

    void deleteByCorreo(String correo);
}
