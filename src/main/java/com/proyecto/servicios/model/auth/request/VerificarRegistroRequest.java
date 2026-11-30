package com.proyecto.servicios.model.auth.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import lombok.Getter;
import lombok.Setter;

/** Verificacion del codigo enviado al correo al registrar. */
@Getter
@Setter
@Schema(description = "Verificacion de correo (activacion de cuenta)")
public class VerificarRegistroRequest {

    @NotBlank(message = "El correo es obligatorio.")
    @Email(message = "Correo invalido.")
    private String correo;

    @NotBlank(message = "El codigo es obligatorio.")
    @Pattern(regexp = "^[0-9]{6}$", message = "El codigo debe tener 6 digitos.")
    private String codigo;
}
