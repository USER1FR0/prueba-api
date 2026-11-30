package com.proyecto.servicios.service.auth;

import com.proyecto.servicios.model.auth.request.LoginRequest;
import com.proyecto.servicios.model.auth.request.VerificarOtpRequest;
import com.proyecto.servicios.model.auth.response.LoginResponse;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;

public interface AuthService {

    /** Paso 1: valida credenciales y envia el OTP. Devuelve el token temporal (aun sin JWT). */
    PreAuthResponse login(LoginRequest request);

    /** Paso 2: valida el OTP y emite el JWT definitivo. */
    LoginResponse verificarOtp(VerificarOtpRequest request);

    /** Cierra la sesion activa del usuario autenticado. */
    void logout(String correo);
}
