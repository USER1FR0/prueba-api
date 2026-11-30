package com.proyecto.servicios.repositories.auth;

import com.proyecto.servicios.entity.auth.CodigoRegistro;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface CodigoRegistroRepository extends JpaRepository<CodigoRegistro, Long> {
    Optional<CodigoRegistro> findByCorreo(String correo);
    void deleteByCorreo(String correo);
}
