package com.proyecto.servicios.client.postal;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import lombok.Getter;
import lombok.Setter;

import java.util.List;

/** Respuesta de Postali GET /api/v1/mx/cp/{cp}. */
@Getter
@Setter
@JsonIgnoreProperties(ignoreUnknown = true)
public class PostaliResponse {

    private String cp;
    private String estado;
    private String municipio;
    private List<Asentamiento> asentamientos;

    @Getter
    @Setter
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Asentamiento {
        private String nombre;   // colonia
        private String tipo;     // Colonia, Pueblo, etc.
        private String ciudad;
        private String zona;
    }
}
