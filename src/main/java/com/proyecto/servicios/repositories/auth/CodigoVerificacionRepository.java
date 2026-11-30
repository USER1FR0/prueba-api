package com.proyecto.servicios.repositories.auth;

import com.proyecto.servicios.entity.auth.CodigoVerificacion;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDateTime;
import java.util.Optional;

public interface CodigoVerificacionRepository extends JpaRepository<CodigoVerificacion, Long> {

    Optional<CodigoVerificacion> findByPreAuthToken(String preAuthToken);

    /** Rate limit: cuantos codigos se han emitido a un usuario desde cierto instante. */
    long countByUsuarioIdAndFechaCreacionAfter(Long usuarioId, LocalDateTime desde);
}
