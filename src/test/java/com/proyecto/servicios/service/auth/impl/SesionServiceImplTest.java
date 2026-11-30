package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.SesionActiva;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.repositories.auth.SesionActivaRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class SesionServiceImplTest {

    @Mock private SesionActivaRepository repository;
    private SesionServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new SesionServiceImpl(repository);
        when(repository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private SesionActiva sesion(String correo, String jti) {
        SesionActiva s = new SesionActiva();
        s.setCorreo(correo);
        s.setJti(jti);
        return s;
    }

    @Test
    void iniciar_sinSesionPrevia_creaYDevuelveJti() {
        when(repository.findByCorreo("a@a.com")).thenReturn(Optional.empty());

        String jti = service.iniciar("a@a.com", false);

        assertNotNull(jti);
        verify(repository).save(any());
    }

    @Test
    void iniciar_conSesionActivaYSinForzar_lanzaConflicto() {
        when(repository.findByCorreo("a@a.com")).thenReturn(Optional.of(sesion("a@a.com", "viejo")));

        assertThrows(ConflictoException.class, () -> service.iniciar("a@a.com", false));
        verify(repository, never()).save(any());
    }

    @Test
    void iniciar_conSesionActivaYForzar_desplazaLaAnterior() {
        SesionActiva previa = sesion("a@a.com", "viejo");
        when(repository.findByCorreo("a@a.com")).thenReturn(Optional.of(previa));

        String jti = service.iniciar("a@a.com", true);

        assertNotNull(jti);
        assertNotEquals("viejo", jti);
        assertEquals(jti, previa.getJti());
        verify(repository).save(previa);
    }

    @Test
    void esActiva_true_siCoincideJti() {
        when(repository.findByCorreo("a@a.com")).thenReturn(Optional.of(sesion("a@a.com", "jti-1")));
        assertTrue(service.esActiva("a@a.com", "jti-1"));
    }

    @Test
    void esActiva_false_siNoCoincideONoExiste() {
        when(repository.findByCorreo("a@a.com")).thenReturn(Optional.of(sesion("a@a.com", "jti-1")));
        assertFalse(service.esActiva("a@a.com", "otro"));
        when(repository.findByCorreo("b@b.com")).thenReturn(Optional.empty());
        assertFalse(service.esActiva("b@b.com", "x"));
    }

    @Test
    void cerrar_eliminaLaSesion() {
        service.cerrar("a@a.com");
        verify(repository).deleteByCorreo("a@a.com");
    }
}
