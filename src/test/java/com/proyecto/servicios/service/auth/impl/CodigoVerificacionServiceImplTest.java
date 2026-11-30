package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.CodigoVerificacion;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;
import com.proyecto.servicios.repositories.auth.CodigoVerificacionRepository;
import com.proyecto.servicios.service.auth.CorreoService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.LocalDateTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class CodigoVerificacionServiceImplTest {

    @Mock private CodigoVerificacionRepository repository;
    @Mock private CorreoService correoService;
    @Mock private PasswordEncoder passwordEncoder;

    private CodigoVerificacionServiceImpl service;

    @BeforeEach
    void setUp() {
        // longitud=6, vigencia=5, maxIntentos=5, rateMax=5, ventana=15
        service = new CodigoVerificacionServiceImpl(repository, correoService, passwordEncoder, 6, 5, 5, 5, 15);
        when(repository.save(any())).thenAnswer(i -> i.getArgument(0));
        when(passwordEncoder.encode(anyString())).thenReturn("hash");
    }

    private Usuario usuario() {
        Usuario u = new Usuario();
        u.setId(1L);
        u.setCorreo("a@a.com");
        return u;
    }

    private CodigoVerificacion cv(boolean usado, boolean expirado, int intentos) {
        CodigoVerificacion c = new CodigoVerificacion();
        c.setUsuarioId(1L);
        c.setPreAuthToken("tok");
        c.setCodigoHash("hash");
        c.setUsado(usado);
        c.setIntentos(intentos);
        c.setExpiraEn(expirado ? LocalDateTime.now().minusMinutes(1) : LocalDateTime.now().plusMinutes(5));
        return c;
    }

    // ---------- generar ----------

    @Test
    void generar_ok_guardaYEnviaCorreo() {
        when(repository.countByUsuarioIdAndFechaCreacionAfter(any(), any())).thenReturn(0L);

        PreAuthResponse res = service.generar(usuario());

        assertNotNull(res.preAuthToken());
        verify(repository).save(any());
        verify(correoService).enviarOtp(eq("a@a.com"), anyString(), eq(5));
    }

    @Test
    void generar_superaRateLimit_lanzaYNoEnvia() {
        when(repository.countByUsuarioIdAndFechaCreacionAfter(any(), any())).thenReturn(5L);

        assertThrows(ReglaNegocioException.class, () -> service.generar(usuario()));
        verify(repository, never()).save(any());
        verify(correoService, never()).enviarOtp(any(), any(), anyInt());
    }

    // ---------- validar ----------

    @Test
    void validar_codigoCorrecto_marcaUsadoYDevuelveUsuario() {
        when(repository.findByPreAuthToken("tok")).thenReturn(Optional.of(cv(false, false, 0)));
        when(passwordEncoder.matches("482913", "hash")).thenReturn(true);

        Long id = service.validar("tok", "482913");

        assertEquals(1L, id);
        verify(repository).save(argThat(CodigoVerificacion::isUsado));
    }

    @Test
    void validar_tokenInexistente_lanza() {
        when(repository.findByPreAuthToken("nope")).thenReturn(Optional.empty());
        assertThrows(CredencialesInvalidasException.class, () -> service.validar("nope", "000000"));
    }

    @Test
    void validar_yaUsado_lanza() {
        when(repository.findByPreAuthToken("tok")).thenReturn(Optional.of(cv(true, false, 0)));
        assertThrows(CredencialesInvalidasException.class, () -> service.validar("tok", "482913"));
    }

    @Test
    void validar_expirado_lanza() {
        when(repository.findByPreAuthToken("tok")).thenReturn(Optional.of(cv(false, true, 0)));
        assertThrows(CredencialesInvalidasException.class, () -> service.validar("tok", "482913"));
    }

    @Test
    void validar_intentosAgotados_lanza() {
        when(repository.findByPreAuthToken("tok")).thenReturn(Optional.of(cv(false, false, 5)));
        assertThrows(CredencialesInvalidasException.class, () -> service.validar("tok", "482913"));
    }

    @Test
    void validar_codigoIncorrecto_incrementaIntentosYLanza() {
        CodigoVerificacion c = cv(false, false, 0);
        when(repository.findByPreAuthToken("tok")).thenReturn(Optional.of(c));
        when(passwordEncoder.matches("000000", "hash")).thenReturn(false);

        assertThrows(CredencialesInvalidasException.class, () -> service.validar("tok", "000000"));
        assertEquals(1, c.getIntentos());
        verify(repository).save(c);
    }
}
