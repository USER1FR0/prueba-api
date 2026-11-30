package com.proyecto.servicios.controller;

import com.proyecto.servicios.catalogo.EstadoTransaccion;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.catalogo.Rol;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.model.common.ApiResponse;
import com.proyecto.servicios.model.transaccion.request.ConsultaOperacionRequest;
import com.proyecto.servicios.model.transaccion.request.HistorialClienteRequest;
import com.proyecto.servicios.model.transaccion.request.HistorialRequest;
import com.proyecto.servicios.model.transaccion.request.TransaccionRequest;
import com.proyecto.servicios.model.transaccion.response.TransaccionResponse;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.service.auth.TotpService;
import com.proyecto.servicios.service.transaccion.TransaccionService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

/**
 * Pagos y recargas con GestoPago. El cliente se toma del token (nunca del body).
 * Cada operacion exige 2FA: codigo TOTP (Google Authenticator) en web, o biometria en movil.
 */
@RestController
@RequestMapping("/api/v1/transacciones")
@Tag(name = "Transacciones", description = "Pagos y recargas vía GestoPago con confirmacion 2FA (TOTP/biometria).")
public class TransaccionController {

    private final TransaccionService transaccionService;
    private final TotpService totpService;
    private final UsuarioRepository usuarioRepository;

    public TransaccionController(TransaccionService transaccionService,
                                 TotpService totpService,
                                 UsuarioRepository usuarioRepository) {
        this.transaccionService = transaccionService;
        this.totpService = totpService;
        this.usuarioRepository = usuarioRepository;
    }

    @Operation(summary = "Ejecutar pago o recarga",
            description = "Exige confirmacion: codigo TOTP (campo codigoOtp) en web, o confirmadoBiometrico=true en movil. "
                    + "200 aplicada, 202 en confirmacion, 400/401/403/404/409 validaciones, 422 rechazada, 503 proveedor.")
    @PostMapping
    public ResponseEntity<ApiResponse<TransaccionResponse>> pagar(@Valid @RequestBody TransaccionRequest request) {
        String correo = correoSesion();
        bloquearSiEjecutivo(correo);
        confirmarOperacion(correo, request);
        TransaccionResponse res = transaccionService.pagar(correo, request);
        HttpStatus status = res.estado() == EstadoTransaccion.EN_CONFIRMACION ? HttpStatus.ACCEPTED : HttpStatus.OK;
        return ResponseEntity.status(status).body(ApiResponse.ok(res));
    }

    @Operation(summary = "Historial de un cliente (ejecutivo)",
            description = "El ejecutivo consulta el historial de compras de un cliente por su id. Solo ADMIN.")
    @PostMapping("/historial-cliente")
    public ResponseEntity<ApiResponse<List<TransaccionResponse>>> historialCliente(@Valid @RequestBody HistorialClienteRequest request) {
        exigirAdmin();
        return ResponseEntity.ok(ApiResponse.ok(
                transaccionService.historialDeCliente(request.getClienteId(), request.getPage(), request.getSize())));
    }

    @Operation(summary = "Consultar estado de una operación")
    @PostMapping("/consulta")
    public ResponseEntity<ApiResponse<TransaccionResponse>> consultar(@Valid @RequestBody ConsultaOperacionRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                transaccionService.consultar(correoSesion(), request.getReferenciaOperacion())));
    }

    @Operation(summary = "Historial de operaciones",
            description = "Lista TODAS las operaciones del usuario autenticado, mas recientes primero, paginadas.")
    @PostMapping("/historial")
    public ResponseEntity<ApiResponse<List<TransaccionResponse>>> historial(@Valid @RequestBody(required = false) HistorialRequest request) {
        HistorialRequest req = (request != null) ? request : new HistorialRequest();
        return ResponseEntity.ok(ApiResponse.ok(
                transaccionService.historial(correoSesion(), req.getPage(), req.getSize())));
    }

    /**
     * Segundo factor por operacion:
     *  - Movil: confirmadoBiometrico=true (la biometria autentica al titular en el dispositivo).
     *  - Web: codigo TOTP de Google Authenticator, validado contra el secreto del usuario.
     */
    private void confirmarOperacion(String correo, TransaccionRequest request) {
        if (request.isConfirmadoBiometrico()) {
            return;
        }
        Usuario usuario = usuarioRepository.findByCorreo(correo)
                .orElseThrow(() -> new RecursoNoEncontradoException("Usuario no encontrado."));
        if (!Boolean.TRUE.equals(usuario.getTotpEnrolado())) {
            throw new CredencialesInvalidasException("Configura Google Authenticator antes de operar.");
        }
        if (request.getCodigoOtp() == null || request.getCodigoOtp().isBlank()
                || !totpService.validar(usuario.getTotpSecret(), request.getCodigoOtp())) {
            throw new CredencialesInvalidasException("Codigo de Google Authenticator invalido.");
        }
    }

    /** El ejecutivo (ADMIN) administra, no opera: no puede realizar transacciones propias. */
    private void bloquearSiEjecutivo(String correo) {
        usuarioRepository.findByCorreo(correo).ifPresent(u -> {
            if (u.getRol() == Rol.ADMIN) {
                throw new ReglaNegocioException("Un ejecutivo no puede realizar transacciones. Usa una cuenta de cliente.");
            }
        });
    }

    private void exigirAdmin() {
        usuarioRepository.findByCorreo(correoSesion()).ifPresentOrElse(u -> {
            if (u.getRol() != Rol.ADMIN) {
                throw new ReglaNegocioException("Solo un ejecutivo puede consultar el historial de otros clientes.");
            }
        }, () -> { throw new RecursoNoEncontradoException("Usuario no encontrado."); });
    }

    private String correoSesion() {
        return SecurityContextHolder.getContext().getAuthentication().getName();
    }
}
