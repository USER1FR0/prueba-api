package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.entity.onboarding.Domicilio;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.mapper.ClienteMapper;
import com.proyecto.servicios.model.onboarding.request.ClienteFiltroRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteUpdateRequest;
import com.proyecto.servicios.model.onboarding.request.DomicilioRequest;
import com.proyecto.servicios.model.onboarding.response.ClienteResponse;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.service.CuentaService;
import com.proyecto.servicios.service.auth.UsuarioService;
import com.proyecto.servicios.service.auth.VerificacionRegistroService;
import com.proyecto.servicios.service.postal.PostalCodeService;
import com.proyecto.servicios.service.postal.ResultadoValidacionCP;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class ClienteServiceImplTest {

    @Mock private ClienteRepository clienteRepository;
    @Mock private ClienteMapper clienteMapper;
    @Mock private CuentaService cuentaService;
    @Mock private PostalCodeService postalCodeService;
    @Mock private UsuarioService usuarioService;
    @Mock private VerificacionRegistroService verificacionRegistroService;

    private ClienteServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new ClienteServiceImpl(clienteRepository, clienteMapper, cuentaService,
                postalCodeService, usuarioService, verificacionRegistroService);
        when(clienteMapper.toResponse(any())).thenReturn(new ClienteResponse());
        when(cuentaService.consultarPorCliente(any())).thenReturn(List.of());
        when(clienteRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private Cliente clienteConDomicilio(long id, String correo) {
        Cliente c = new Cliente();
        c.setId(id);
        c.setCorreo(correo);
        c.setActivo(true);
        c.setDomicilio(new Domicilio());
        return c;
    }

    private DomicilioRequest domReq(String cp, String pais) {
        DomicilioRequest d = new DomicilioRequest();
        d.setCodigoPostal(cp);
        d.setPais(pais);
        return d;
    }

    private ClienteRequest registroValido() {
        ClienteRequest r = new ClienteRequest();
        r.setCurp("CURP000000HGTXYZ09");
        r.setRfc("RFC0000009A1");
        r.setCorreo("nuevo@example.com");
        r.setPassword("Passw0rd!");
        r.setDomicilio(domReq("37800", "MX"));
        return r;
    }

    // ---------- registrar ----------

    @Test
    void registrar_ok_creaClienteCuentaYUsuario() {
        when(clienteRepository.existsByCurp(any())).thenReturn(false);
        when(clienteRepository.existsByRfc(any())).thenReturn(false);
        when(clienteRepository.existsByCorreo(any())).thenReturn(false);
        when(postalCodeService.validar("37800", "MX")).thenReturn(ResultadoValidacionCP.VALIDO);
        when(clienteMapper.toEntity(any())).thenReturn(clienteConDomicilio(7L, "nuevo@example.com"));
        when(verificacionRegistroService.estaVerificado(any())).thenReturn(true);

        service.registrar(registroValido());

        verify(clienteRepository).save(any());
        verify(cuentaService).crearCuentaInicialParaCliente(eq(7L), isNull());
        verify(usuarioService).crearParaCliente(eq(7L), eq("nuevo@example.com"), eq("Passw0rd!"));
    }

    @Test
    void registrar_passwordInvalido_lanzaReglaNegocio() {
        ClienteRequest req = registroValido();
        req.setPassword("corta");
        assertThrows(ReglaNegocioException.class, () -> service.registrar(req));
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrar_curpDuplicada_lanzaConflicto() {
        when(clienteRepository.existsByCurp(any())).thenReturn(true);
        assertThrows(ConflictoException.class, () -> service.registrar(registroValido()));
    }

    @Test
    void registrar_codigoPostalInexistente_lanzaReglaNegocio() {
        when(clienteRepository.existsByCurp(any())).thenReturn(false);
        when(clienteRepository.existsByRfc(any())).thenReturn(false);
        when(clienteRepository.existsByCorreo(any())).thenReturn(false);
        when(postalCodeService.validar("37800", "MX")).thenReturn(ResultadoValidacionCP.NO_EXISTE);

        assertThrows(ReglaNegocioException.class, () -> service.registrar(registroValido()));
        verify(clienteRepository, never()).save(any());
    }

    // ---------- actualizarParcial ----------

    @Test
    void actualizarParcial_correoEnUso_lanzaConflicto() {
        Cliente c = clienteConDomicilio(1L, "viejo@example.com");
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(c));
        when(clienteRepository.existsByCorreo("usado@example.com")).thenReturn(true);
        ClienteUpdateRequest req = new ClienteUpdateRequest();
        req.setId(1L);
        req.setCorreo("usado@example.com");

        assertThrows(ConflictoException.class, () -> service.actualizarParcial(req));
    }

    @Test
    void actualizarParcial_conDomicilio_validaYSincronizaCorreo() {
        Cliente c = clienteConDomicilio(1L, "viejo@example.com");
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(c));
        when(clienteRepository.existsByCorreo("nuevo@example.com")).thenReturn(false);
        when(postalCodeService.validar("37800", "MX")).thenReturn(ResultadoValidacionCP.VALIDO);
        // el mapper (mock) debe reflejar el nuevo correo en la entidad, como lo haria MapStruct
        doAnswer(inv -> {
            ClienteUpdateRequest rq = inv.getArgument(0);
            Cliente cl = inv.getArgument(1);
            cl.setCorreo(rq.getCorreo());
            return null;
        }).when(clienteMapper).actualizarCliente(any(), any());
        ClienteUpdateRequest req = new ClienteUpdateRequest();
        req.setId(1L);
        req.setCorreo("nuevo@example.com");
        req.setDomicilio(domReq("37800", "MX"));

        service.actualizarParcial(req);

        verify(clienteRepository).save(c);
        verify(usuarioService).sincronizarCorreo(1L, "nuevo@example.com");
    }

    @Test
    void actualizarParcial_clienteInexistente_lanza() {
        when(clienteRepository.findById(9L)).thenReturn(Optional.empty());
        ClienteUpdateRequest req = new ClienteUpdateRequest();
        req.setId(9L);
        assertThrows(RecursoNoEncontradoException.class, () -> service.actualizarParcial(req));
    }

    // ---------- bajaLogica ----------

    @Test
    void bajaLogica_desactivaClienteCuentasYUsuario() {
        Cliente c = clienteConDomicilio(1L, "a@a.com");
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(c));

        service.bajaLogica(1L);

        assertFalse(c.getActivo());
        verify(clienteRepository).save(c);
        verify(cuentaService).inactivarCuentasDeCliente(1L);
        verify(usuarioService).inactivarPorCliente(1L);
    }

    // ---------- buscar ----------

    @Test
    @SuppressWarnings("unchecked")
    void buscar_devuelveListaMapeada() {
        when(clienteRepository.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(clienteConDomicilio(1L, "a@a.com"))));
        ClienteFiltroRequest filtro = new ClienteFiltroRequest();
        filtro.setPage(0);
        filtro.setSize(10);

        List<ClienteResponse> res = service.buscar(filtro);

        assertEquals(1, res.size());
    }
}
