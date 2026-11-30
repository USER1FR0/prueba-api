package com.proyecto.servicios.model.transaccion.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

/** Historial de compras de un cliente especifico (uso del ejecutivo). */
@Getter
@Setter
@Schema(description = "Historial de compras de un cliente (solo ADMIN)")
public class HistorialClienteRequest {

    @NotNull(message = "El id del cliente es obligatorio.")
    private Long clienteId;

    @Min(value = 0, message = "La pagina no puede ser negativa.")
    private Integer page;

    @Min(value = 1, message = "El tamano de pagina debe ser al menos 1.")
    private Integer size;
}
