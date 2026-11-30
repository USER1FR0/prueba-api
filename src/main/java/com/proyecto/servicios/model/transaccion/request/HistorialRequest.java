package com.proyecto.servicios.model.transaccion.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;
import lombok.Getter;
import lombok.Setter;

/** Criterios de paginacion del historial (por body, sin @RequestParam). */
@Getter
@Setter
@Schema(description = "Paginacion del historial de compras")
public class HistorialRequest {

    @Min(value = 0, message = "La pagina no puede ser negativa.")
    @Schema(description = "Numero de pagina (0-based)", example = "0")
    private Integer page;

    @Min(value = 1, message = "El tamano de pagina debe ser al menos 1.")
    @Schema(description = "Tamano de pagina", example = "10")
    private Integer size;
}
