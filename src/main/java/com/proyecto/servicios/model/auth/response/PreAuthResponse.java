package com.proyecto.servicios.model.auth.response;

import io.swagger.v3.oas.annotations.media.Schema;

import java.time.Instant;

/** Paso 1 del login: credenciales OK. Segun 'modo', el cliente pide codigo TOTP o muestra el QR de enrolamiento. */
@Schema(description = "Credenciales validas; indica el modo de segundo factor (TOTP o ENROLAR)")
public record PreAuthResponse(
        @Schema(description = "Token temporal para completar el paso 2") String preAuthToken,
        @Schema(description = "Instante de expiracion (UTC)") Instant expiraEn,
        @Schema(description = "Mensaje para el usuario") String mensaje,
        @Schema(description = "TOTP (ya enrolado) o ENROLAR (primera vez, mostrar QR)") String modo,
        @Schema(description = "URI otpauth:// (solo en ENROLAR)") String otpauthUri,
        @Schema(description = "QR como data URI PNG (solo en ENROLAR)") String qr) {
}
