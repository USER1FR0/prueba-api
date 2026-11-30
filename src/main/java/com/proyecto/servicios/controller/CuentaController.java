package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.common.ApiResponse;
import com.proyecto.servicios.model.onboarding.request.AsignarSaldoRequest;
import com.proyecto.servicios.model.onboarding.request.CuentaFiltroRequest;
import com.proyecto.servicios.model.onboarding.request.CuentaRequest;
import com.proyecto.servicios.model.onboarding.request.CuentaUpdateRequest;
import com.proyecto.servicios.model.onboarding.request.NumeroCuentaRequest;
import com.proyecto.servicios.model.onboarding.response.CuentaResponse;
import com.proyecto.servicios.model.onboarding.response.SaldoResponse;
import com.proyecto.servicios.service.CuentaService;
import com.proyecto.servicios.service.auth.TotpService;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.catalogo.Rol;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/cuentas")
@Tag(name = "Cuentas", description = "Creacion, consulta, saldo y cambio de estatus de cuentas. Identificadores y filtros en el body.")
public class CuentaController {

    private final CuentaService cuentaService;
    private final TotpService totpService;
    private final UsuarioRepository usuarioRepository;

    public CuentaController(CuentaService cuentaService, TotpService totpService,
                            UsuarioRepository usuarioRepository) {
        this.cuentaService = cuentaService;
        this.totpService = totpService;
        this.usuarioRepository = usuarioRepository;
    }

    @Operation(summary = "Crear cuenta",
            description = "Crea una cuenta para un cliente activo. 201 exito; 400 saldo negativo; 404 cliente; 409 cliente inactivo.")
    @PostMapping
    public ResponseEntity<ApiResponse<CuentaResponse>> crear(@Valid @RequestBody CuentaRequest request) {
        return new ResponseEntity<>(ApiResponse.ok(cuentaService.crearCuenta(request)), HttpStatus.CREATED);
    }

    @Operation(summary = "Buscar cuentas (filtros combinables)",
            description = "Sin filtros devuelve las activas; combina numeroCuenta, clienteId y/o estatus. Incluye paginacion (page, size).")
    @PostMapping("/buscar")
    public ResponseEntity<ApiResponse<List<CuentaResponse>>> buscar(@RequestBody CuentaFiltroRequest filtro) {
        return ResponseEntity.ok(ApiResponse.ok(cuentaService.buscar(filtro)));
    }

    @Operation(summary = "Mis cuentas",
            description = "Cuentas del cliente autenticado (resuelto por el token).")
    @GetMapping("/mias")
    public ResponseEntity<ApiResponse<List<CuentaResponse>>> mias() {
        String correo = SecurityContextHolder.getContext().getAuthentication().getName();
        return ResponseEntity.ok(ApiResponse.ok(cuentaService.consultarPorCorreo(correo)));
    }

    @Operation(summary = "Consultar saldo", description = "Devuelve el saldo de la cuenta indicada en el body.")
    @PostMapping("/saldo")
    public ResponseEntity<ApiResponse<SaldoResponse>> saldo(@Valid @RequestBody NumeroCuentaRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(cuentaService.consultarSaldo(request.getNumeroCuenta())));
    }

    @Operation(summary = "Asignar/abonar saldo (ejecutivo)",
            description = "El ejecutivo agrega saldo a una cuenta. Solo ADMIN.")
    @PostMapping("/asignar-saldo")
    public ResponseEntity<ApiResponse<com.proyecto.servicios.model.onboarding.response.CuentaResponse>> asignarSaldo(
            @jakarta.validation.Valid @RequestBody AsignarSaldoRequest request) {
        // Abonar es una operacion riesgosa: solo ADMIN y confirmada con 2FA (TOTP) del ejecutivo.
        String correo = SecurityContextHolder.getContext().getAuthentication().getName();
        Usuario admin = usuarioRepository.findByCorreo(correo)
                .orElseThrow(() -> new RecursoNoEncontradoException("Usuario no encontrado."));
        if (admin.getRol() != Rol.ADMIN) {
            throw new ReglaNegocioException("Solo un ejecutivo puede asignar saldo.");
        }
        if (!Boolean.TRUE.equals(admin.getTotpEnrolado())) {
            throw new CredencialesInvalidasException("Configura Google Authenticator antes de abonar.");
        }
        // 2FA: biometria (movil) O codigo TOTP (web/movil).
        if (!request.isConfirmadoBiometrico()) {
            if (request.getCodigoOtp() == null || request.getCodigoOtp().isBlank()
                    || !totpService.validar(admin.getTotpSecret(), request.getCodigoOtp())) {
                throw new CredencialesInvalidasException("Codigo de Google Authenticator invalido.");
            }
        }
        return ResponseEntity.ok(ApiResponse.ok(
                cuentaService.abonarSaldo(request.getNumeroCuenta(), request.getMonto())));
    }

    @Operation(summary = "Actualizar estatus de cuenta",
            description = "Cambia el estatus (ACTIVA/INACTIVA). El numero de cuenta va en el body.")
    @PatchMapping
    public ResponseEntity<ApiResponse<CuentaResponse>> actualizar(@Valid @RequestBody CuentaUpdateRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                cuentaService.actualizarParcial(request.getNumeroCuenta(), request)));
    }
}
