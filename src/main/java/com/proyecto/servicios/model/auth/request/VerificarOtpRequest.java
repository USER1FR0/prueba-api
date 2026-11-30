package com.proyecto.servicios.model.auth.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import lombok.Getter;
import lombok.Setter;

/** Paso 2 del login: validacion del segundo factor. */
@Getter
@Setter
@Schema(description = "Verificacion del codigo OTP (segundo factor)")
public class VerificarOtpRequest {

    @NotBlank(message = "El preAuthToken es obligatorio.")
    @Schema(description = "Token temporal devuelto por el paso 1 (login)")
    private String preAuthToken;

    @Pattern(regexp = "^$|^[0-9]{6}$", message = "El codigo debe tener 6 digitos.")
    @Schema(description = "Codigo TOTP (obligatorio salvo que confirmadoBiometrico sea true)", example = "482913")
    private String codigo;

    @Schema(description = "Movil: true cuando el segundo factor se confirmo con biometria (solo si ya esta enrolado)", example = "false")
    private boolean confirmadoBiometrico;

    @Schema(description = "Si ya hay una sesion activa, true la cierra y continua; false (default) devuelve conflicto", example = "false")
    private boolean forzarSesion;
}
