package com.proyecto.servicios.model.onboarding.response;

import io.swagger.v3.oas.annotations.media.Schema;

import java.util.List;

/** Datos de un codigo postal para autollenar el domicilio. */
@Schema(description = "Datos de un codigo postal (estado, municipio, colonias)")
public record CodigoPostalResponse(
        String codigoPostal,
        String estado,
        String municipio,
        String ciudad,
        String pais,
        List<String> colonias) {
}
