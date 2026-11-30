package com.proyecto.servicios.model.onboarding.response;

import io.swagger.v3.oas.annotations.media.Schema;

/** Disponibilidad de identificadores unicos para validar en el registro (por paso). */
@Schema(description = "Indica si correo, CURP y RFC estan disponibles (no registrados)")
public record DisponibilidadResponse(
        boolean correoDisponible,
        boolean curpDisponible,
        boolean rfcDisponible) {
}
