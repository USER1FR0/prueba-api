package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.auth.request.LoginRequest;
import com.proyecto.servicios.model.auth.request.ReenviarRegistroRequest;
import com.proyecto.servicios.model.auth.request.VerificarOtpRequest;
import com.proyecto.servicios.model.auth.request.VerificarRegistroRequest;
import com.proyecto.servicios.model.auth.response.LoginResponse;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;
import com.proyecto.servicios.model.common.ApiResponse;
import com.proyecto.servicios.service.auth.AuthService;
import com.proyecto.servicios.service.auth.VerificacionRegistroService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
@Tag(name = "Autenticacion", description = "Login en dos pasos con segundo factor (OTP por correo).")
public class AuthController {

    private final AuthService authService;
    private final VerificacionRegistroService verificacionRegistroService;

    public AuthController(AuthService authService, VerificacionRegistroService verificacionRegistroService) {
        this.authService = authService;
        this.verificacionRegistroService = verificacionRegistroService;
    }

    @Operation(summary = "Paso 1: iniciar sesion",
            description = "Valida credenciales y envia un codigo OTP al correo. Devuelve un token temporal (preAuthToken). "
                    + "Aun NO entrega el JWT. 200 OTP enviado; 400 datos; 401 credenciales invalidas.")
    @PostMapping("/login")
    public ResponseEntity<ApiResponse<PreAuthResponse>> login(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(authService.login(request)));
    }

    @Operation(summary = "Verificar correo (activar cuenta)",
            description = "Valida el codigo enviado al correo al registrarse y activa la cuenta.")
    @PostMapping("/verificar-registro")
    public ResponseEntity<ApiResponse<Void>> verificarRegistro(@Valid @RequestBody VerificarRegistroRequest request) {
        verificacionRegistroService.verificar(request.getCorreo(), request.getCodigo());
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @Operation(summary = "Reenviar codigo de verificacion")
    @PostMapping("/reenviar-registro")
    public ResponseEntity<ApiResponse<Void>> reenviarRegistro(@Valid @RequestBody ReenviarRegistroRequest request) {
        verificacionRegistroService.enviar(request.getCorreo());
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @Operation(summary = "Cerrar sesion",
            description = "Cierra la sesion activa del usuario autenticado. Tras esto, su token deja de ser valido.")
    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout() {
        authService.logout(SecurityContextHolder.getContext().getAuthentication().getName());
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @Operation(summary = "Paso 2: verificar OTP",
            description = "Valida el codigo OTP del paso 1 y emite el JWT. 200 token emitido; 401 codigo invalido, "
                    + "expirado o intentos agotados.")
    @PostMapping("/verificar-otp")
    public ResponseEntity<ApiResponse<LoginResponse>> verificarOtp(@Valid @RequestBody VerificarOtpRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(authService.verificarOtp(request)));
    }
}
