package com.proyecto.servicios.entity.auth;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/** Codigo de verificacion de correo al registrar (activa la cuenta). Un codigo activo por correo. */
@Entity
@Table(name = "codigos_registro")
@Getter
@Setter
public class CodigoRegistro {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "correo", nullable = false, unique = true, length = 150)
    private String correo;

    @Column(name = "codigo_hash", nullable = false, length = 100)
    private String codigoHash;

    @Column(name = "expira_en", nullable = false)
    private LocalDateTime expiraEn;

    @Column(name = "intentos", nullable = false)
    private int intentos;

    @Column(name = "fecha_creacion", nullable = false)
    private LocalDateTime fechaCreacion;

    @Column(name = "verificado", nullable = false)
    private boolean verificado;

    @Column(name = "verificado_en")
    private LocalDateTime verificadoEn;

    @PrePersist
    void onCreate() {
        if (fechaCreacion == null) fechaCreacion = LocalDateTime.now();
    }

    public boolean expirado() {
        return LocalDateTime.now().isAfter(expiraEn);
    }
}
