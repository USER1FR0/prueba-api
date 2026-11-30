package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.catalogo.Rol;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.model.auth.request.LoginRequest;
import com.proyecto.servicios.model.auth.request.VerificarOtpRequest;
import com.proyecto.servicios.model.auth.response.LoginResponse;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.security.JwtProvider;
import com.proyecto.servicios.service.auth.CodigoVerificacionService;
import com.proyecto.servicios.service.auth.CodigoVerificacionService.Desafio;
import com.proyecto.servicios.service.auth.SesionService;
import com.proyecto.servicios.service.auth.TotpService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Instant;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class AuthServiceImplTest {

    @Mock private UsuarioRepository usuarioRepository;
    @Mock private PasswordEncoder passwordEncoder;
    @Mock private JwtProvider jwtProvider;
    @Mock private CodigoVerificacionService codigoVerificacionService;
    @Mock private SesionService sesionService;
    @Mock private TotpService totpService;

    private AuthServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new AuthServiceImpl(usuarioRepository, passwordEncoder, jwtProvider,
                codigoVerificacionService, sesionService, totpService);
    }

    private Usuario usuario(long id, String correo, String hash, boolean activo, boolean enrolado) {
        Usuario u = new Usuario();
        u.setId(id);
        u.setCorreo(correo);
        u.setPasswordHash(hash);
        u.setActivo(activo);
        u.setRol(Rol.CLIENTE);
        u.setTotpEnrolado(enrolado);
        u.setTotpSecret(enrolado ? "SECRETO" : null);
        return u;
    }

    private LoginRequest login(String correo, String pass) {
        LoginRequest r = new LoginRequest();
        r.setCorreo(correo);
        r.setPassword(pass);
        return r;
    }

    private VerificarOtpRequest verif(String token, String codigo, boolean forzar) {
        VerificarOtpRequest r = new VerificarOtpRequest();
        r.setPreAuthToken(token);
        r.setCodigo(codigo);
        r.setForzarSesion(forzar);
        return r;
    }

    @Test
    void login_noEnrolado_devuelveModoEnrolarConQr() {
        Usuario u = usuario(1L, "a@a.com", "hash", true, false);
        when(usuarioRepository.findByCorreo("a@a.com")).thenReturn(Optional.of(u));
        when(passwordEncoder.matches("secreta", "hash")).thenReturn(true);
        when(codigoVerificacionService.generarDesafio(u))
                .thenReturn(new Desafio("tok-123", Instant.now()));
        when(totpService.generarSecreto()).thenReturn("NUEVO");
        when(totpService.qrDataUri(eq("a@a.com"), any())).thenReturn("data:image/png;base64,AA");

        PreAuthResponse res = service.login(login("a@a.com", "secreta"));

        assertEquals("tok-123", res.preAuthToken());
        assertEquals("ENROLAR", res.modo());
        assertNotNull(res.qr());
        verify(jwtProvider, never()).generar(any(), any(), any());
    }

    @Test
    void login_enrolado_devuelveModoTotpSinQr() {
        Usuario u = usuario(1L, "a@a.com", "hash", true, true);
        when(usuarioRepository.findByCorreo("a@a.com")).thenReturn(Optional.of(u));
        when(passwordEncoder.matches("secreta", "hash")).thenReturn(true);
        when(codigoVerificacionService.generarDesafio(u))
                .thenReturn(new Desafio("tok-123", Instant.now()));

        PreAuthResponse res = service.login(login("a@a.com", "secreta"));

        assertEquals("TOTP", res.modo());
        assertNull(res.qr());
    }

    @Test
    void login_usuarioInexistente_lanza() {
        when(usuarioRepository.findByCorreo("x@x.com")).thenReturn(Optional.empty());
        assertThrows(CredencialesInvalidasException.class, () -> service.login(login("x@x.com", "p")));
        verify(codigoVerificacionService, never()).generarDesafio(any());
    }

    @Test
    void login_passwordIncorrecto_lanza() {
        Usuario u = usuario(1L, "a@a.com", "hash", true, true);
        when(usuarioRepository.findByCorreo("a@a.com")).thenReturn(Optional.of(u));
        when(passwordEncoder.matches("mala", "hash")).thenReturn(false);
        assertThrows(CredencialesInvalidasException.class, () -> service.login(login("a@a.com", "mala")));
    }

    @Test
    void verificarOtp_totpOk_abreSesionYEmiteJwt() {
        Usuario u = usuario(1L, "a@a.com", "hash", true, true);
        when(codigoVerificacionService.consumirDesafio("tok-123")).thenReturn(1L);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(u));
        when(totpService.validar("SECRETO", "482913")).thenReturn(true);
        when(sesionService.iniciar("a@a.com", false)).thenReturn("jti-1");
        when(jwtProvider.generar("a@a.com", "CLIENTE", "jti-1"))
                .thenReturn(new JwtProvider.TokenGenerado("jwt-xyz", Instant.now(), Instant.now().plusSeconds(3600), 3600000));

        LoginResponse res = service.verificarOtp(verif("tok-123", "482913", false));

        assertEquals("a@a.com", res.correo());
        assertEquals("jwt-xyz", res.token());
        verify(sesionService).iniciar("a@a.com", false);
    }

    @Test
    void verificarOtp_codigoInvalido_lanza() {
        Usuario u = usuario(1L, "a@a.com", "hash", true, true);
        when(codigoVerificacionService.consumirDesafio("tok-123")).thenReturn(1L);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(u));
        when(totpService.validar("SECRETO", "000000")).thenReturn(false);

        assertThrows(CredencialesInvalidasException.class,
                () -> service.verificarOtp(verif("tok-123", "000000", false)));
        verify(sesionService, never()).iniciar(any(), anyBoolean());
    }

    @Test
    void logout_cierraLaSesion() {
        service.logout("a@a.com");
        verify(sesionService).cerrar("a@a.com");
    }
}
