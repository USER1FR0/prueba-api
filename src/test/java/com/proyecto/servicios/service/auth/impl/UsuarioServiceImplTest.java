package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.model.auth.response.UsuarioResponse;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.service.CuentaService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class UsuarioServiceImplTest {

    @Mock private UsuarioRepository usuarioRepository;
    @Mock private PasswordEncoder passwordEncoder;
    @Mock private ClienteRepository clienteRepository;
    @Mock private CuentaService cuentaService;

    private UsuarioServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new UsuarioServiceImpl(usuarioRepository, passwordEncoder, clienteRepository, cuentaService);
        when(usuarioRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private Usuario usuario(long id, String correo, boolean activo) {
        Usuario u = new Usuario();
        u.setId(id);
        u.setClienteId(1L);
        u.setCorreo(correo);
        u.setActivo(activo);
        return u;
    }

    @Test
    void crearParaCliente_ok_guardaConHash() {
        when(usuarioRepository.existsByCorreo("a@a.com")).thenReturn(false);
        when(passwordEncoder.encode("Passw0rd!")).thenReturn("hashed");

        Usuario u = service.crearParaCliente(1L, "a@a.com", "Passw0rd!");

        assertEquals("hashed", u.getPasswordHash());
        assertTrue(u.getActivo());
        verify(usuarioRepository).save(any());
    }

    @Test
    void crearParaCliente_passwordInvalido_lanzaReglaNegocio() {
        assertThrows(ReglaNegocioException.class,
                () -> service.crearParaCliente(1L, "a@a.com", "corta"));
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void crearParaCliente_correoEnUso_lanzaConflicto() {
        when(usuarioRepository.existsByCorreo("a@a.com")).thenReturn(true);
        assertThrows(ConflictoException.class,
                () -> service.crearParaCliente(1L, "a@a.com", "Passw0rd!"));
    }

    @Test
    void inactivarPorCliente_presente_loDesactiva() {
        Usuario u = usuario(5L, "a@a.com", true);
        when(usuarioRepository.findByClienteId(1L)).thenReturn(Optional.of(u));

        service.inactivarPorCliente(1L);

        assertFalse(u.getActivo());
        verify(usuarioRepository).save(u);
    }

    @Test
    void inactivarPorCliente_ausente_noHaceNada() {
        when(usuarioRepository.findByClienteId(1L)).thenReturn(Optional.empty());
        service.inactivarPorCliente(1L);
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void sincronizarCorreo_mismoCorreo_noGuarda() {
        when(usuarioRepository.findByClienteId(1L)).thenReturn(Optional.of(usuario(5L, "a@a.com", true)));
        service.sincronizarCorreo(1L, "A@A.com");
        verify(usuarioRepository, never()).save(any());
    }

    @Test
    void sincronizarCorreo_nuevoEnUso_lanzaConflicto() {
        when(usuarioRepository.findByClienteId(1L)).thenReturn(Optional.of(usuario(5L, "a@a.com", true)));
        when(usuarioRepository.existsByCorreo("b@b.com")).thenReturn(true);
        assertThrows(ConflictoException.class, () -> service.sincronizarCorreo(1L, "b@b.com"));
    }

    @Test
    void sincronizarCorreo_nuevoLibre_actualiza() {
        Usuario u = usuario(5L, "a@a.com", true);
        when(usuarioRepository.findByClienteId(1L)).thenReturn(Optional.of(u));
        when(usuarioRepository.existsByCorreo("b@b.com")).thenReturn(false);

        service.sincronizarCorreo(1L, "b@b.com");

        assertEquals("b@b.com", u.getCorreo());
        verify(usuarioRepository).save(u);
    }

    @Test
    void filtrarPorActivo_null_usaFindAll() {
        when(usuarioRepository.findAll()).thenReturn(List.of(usuario(1L, "a@a.com", true)));
        List<UsuarioResponse> res = service.filtrarPorActivo(null);
        assertEquals(1, res.size());
        verify(usuarioRepository).findAll();
    }

    @Test
    void filtrarPorActivo_valor_usaFindByActivo() {
        when(usuarioRepository.findByActivo(true)).thenReturn(List.of(usuario(1L, "a@a.com", true)));
        service.filtrarPorActivo(true);
        verify(usuarioRepository).findByActivo(true);
    }

    @Test
    void cambiarEstatus_ok() {
        when(usuarioRepository.findById(5L)).thenReturn(Optional.of(usuario(5L, "a@a.com", true)));
        UsuarioResponse res = service.cambiarEstatus(5L, false);
        assertNotNull(res);
        verify(usuarioRepository).save(any());
    }

    @Test
    void cambiarEstatus_inexistente_lanza() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.empty());
        assertThrows(RecursoNoEncontradoException.class, () -> service.cambiarEstatus(9L, true));
    }
}
