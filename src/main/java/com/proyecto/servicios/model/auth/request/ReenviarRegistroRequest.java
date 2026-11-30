package com.proyecto.servicios.model.auth.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.Getter;
import lombok.Setter;

/** Reenvio del codigo de verificacion de correo. */
@Getter
@Setter
@Schema(description = "Reenvio del codigo de verificacion")
public class ReenviarRegistroRequest {

    @NotBlank(message = "El correo es obligatorio.")
    @Email(message = "Correo invalido.")
    private String correo;
}
