package com.proyecto.servicios.model.onboarding.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

/** El ejecutivo abona (agrega) saldo a una cuenta. */
@Getter
@Setter
public class AsignarSaldoRequest {

    @NotBlank(message = "El numero de cuenta es obligatorio")
    private String numeroCuenta;

    @NotNull(message = "El monto es obligatorio")
    @DecimalMin(value = "0.0", inclusive = false, message = "El monto debe ser mayor a cero")
    @Digits(integer = 12, fraction = 2, message = "El monto tiene un formato invalido")
    private BigDecimal monto;

    @NotBlank(message = "El codigo de Google Authenticator es obligatorio")
    @Schema(description = "Codigo TOTP del ejecutivo para confirmar el abono (operacion riesgosa)")
    private String codigoOtp;
}
