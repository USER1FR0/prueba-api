package com.proyecto.servicios.model.catalogo.response;

import io.swagger.v3.oas.annotations.media.Schema;

/** Pais para el catalogo (ISO 3166-1 alpha-2 + nombre en espanol). */
@Schema(description = "Pais (ISO + nombre)")
public record PaisResponse(String iso, String nombre) {
}
