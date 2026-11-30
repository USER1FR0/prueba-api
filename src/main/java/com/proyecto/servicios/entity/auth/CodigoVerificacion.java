package com.proyecto.servicios.entity.auth;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Codigo OTP de un solo uso para el segundo factor (2FA por correo).
 * Se guarda SOLO el hash del codigo; nunca el codigo en claro.
 */
@Entity
@Table(name = "codigos_verificacion")
@Getter
@Setter
public class CodigoVerificacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Usuario al que pertenece el codigo. */
    @Column(name = "usuario_id", nullable = false, updatable = false)
    private Long usuarioId;

    /** Token opaco que liga el paso 1 (login) con el paso 2 (verificar OTP). */
    @Column(name = "pre_auth_token", nullable = false, unique = true, length = 80, updatable = false)
    private String preAuthToken;

    /** Hash del codigo OTP (BCrypt). Nunca el codigo en claro. */
    @Column(name = "codigo_hash", nullable = false, length = 100, updatable = false)
    private String codigoHash;

    @Column(name = "expira_en", nullable = false, updatable = false)
    private LocalDateTime expiraEn;

    @Column(name = "usado", nullable = false)
    private boolean usado;

    @Column(name = "intentos", nullable = false)
    private int intentos;

    @Column(name = "fecha_creacion", nullable = false, updatable = false)
    private LocalDateTime fechaCreacion;

    @PrePersist
    void onCreate() {
        this.fechaCreacion = LocalDateTime.now();
    }

    public boolean expirado() {
        return LocalDateTime.now().isAfter(expiraEn);
    }
}
