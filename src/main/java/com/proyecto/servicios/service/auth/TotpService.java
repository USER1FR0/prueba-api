package com.proyecto.servicios.service.auth;

/** Segundo factor con TOTP (Google Authenticator / Authy). */
public interface TotpService {

    /** Genera un secreto nuevo (base32). */
    String generarSecreto();

    /** URI otpauth:// para configurar la app. */
    String otpauthUri(String correo, String secreto);

    /** Imagen QR (data URI PNG) del otpauth. */
    String qrDataUri(String correo, String secreto);

    /** Valida el codigo de 6 digitos contra el secreto. */
    boolean validar(String secreto, String codigo);
}
