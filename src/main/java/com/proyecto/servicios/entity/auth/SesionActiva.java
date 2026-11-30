package com.proyecto.servicios.entity.auth;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Sesion activa de un usuario (exclusividad server-side: una por correo).
 * El 'jti' es el identificador de la sesion que viaja dentro del JWT; si el jti del
 * token no coincide con el guardado aqui, el token pertenece a una sesion ya finalizada.
 */
@Entity
@Table(name = "sesiones_activas")
@Getter
@Setter
public class SesionActiva {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "correo", nullable = false, unique = true, length = 150)
    private String correo;

    @Column(name = "jti", nullable = false, length = 80)
    private String jti;

    @Column(name = "fecha_inicio", nullable = false)
    private LocalDateTime fechaInicio;
}
