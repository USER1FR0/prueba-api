package com.proyecto.servicios.service.auth;

import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;

public interface CodigoVerificacionService {

    /** Genera un OTP, lo envia por correo y devuelve el token temporal del paso 2. */
    PreAuthResponse generar(Usuario usuario);

    /** Valida el OTP del paso 2. Devuelve el id del usuario si es correcto; lanza si no. */
    Long validar(String preAuthToken, String codigo);

    /** Crea un desafio (preAuthToken) para 2FA por TOTP (sin enviar correo). */
    Desafio generarDesafio(Usuario usuario);

    /** Consume un desafio: valida token (no usado/expirado), lo marca usado y devuelve el usuarioId. */
    Long consumirDesafio(String preAuthToken);

    record Desafio(String preAuthToken, java.time.Instant expiraEn) {}
}
