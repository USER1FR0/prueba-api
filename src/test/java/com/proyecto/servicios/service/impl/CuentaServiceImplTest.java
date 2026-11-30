package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.catalogo.EstatusCuenta;
import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.mapper.CuentaMapper;
import com.proyecto.servicios.model.onboarding.request.CuentaFiltroRequest;
import com.proyecto.servicios.model.onboarding.request.CuentaRequest;
import com.proyecto.servicios.model.onboarding.request.CuentaUpdateRequest;
import com.proyecto.servicios.model.onboarding.response.CuentaResponse;
import com.proyecto.servicios.model.onboarding.response.SaldoResponse;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.repositories.onboarding.CuentaRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class CuentaServiceImplTest {

    @Mock private CuentaRepository cuentaRepository;
    @Mock private ClienteRepository clienteRepository;
    @Mock private CuentaMapper cuentaMapper;
    @Mock private com.proyecto.servicios.service.auth.CorreoService correoService;

    private CuentaServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new CuentaServiceImpl(cuentaRepository, clienteRepository, cuentaMapper,
                new BigDecimal("1000.00"), 10, correoService);
        when(cuentaMapper.toResponse(any())).thenReturn(new CuentaResponse());
        when(cuentaMapper.toResponseList(any())).thenReturn(List.of(new CuentaResponse()));
        when(cuentaRepository.existsByNumeroCuenta(anyString())).thenReturn(false);
        when(cuentaRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private Cliente cliente(long id, boolean activo) {
        Cliente c = new Cliente();
        c.setId(id);
        c.setActivo(activo);
        return c;
    }

    private Cuenta cuenta(String numero, Cliente dueno, String saldo, EstatusCuenta estatus) {
        Cuenta c = new Cuenta();
        c.setNumeroCuenta(numero);
        c.setCliente(dueno);
        c.setSaldo(new BigDecimal(saldo));
        c.setEstatus(estatus);
        return c;
    }

    // ---------- crear ----------

    @Test
    void crearCuenta_conSaldoDado_creaActivaConEseSaldo() {
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(cliente(1L, true)));
        CuentaRequest req = new CuentaRequest();
        req.setClienteId(1L);
        req.setSaldoInicial(new BigDecimal("500.00"));

        service.crearCuenta(req);

        ArgumentCaptor<Cuenta> captor = ArgumentCaptor.forClass(Cuenta.class);
        verify(cuentaRepository).save(captor.capture());
        Cuenta guardada = captor.getValue();
        assertEquals(0, new BigDecimal("500.00").compareTo(guardada.getSaldo()));
        assertEquals(EstatusCuenta.ACTIVA, guardada.getEstatus());
        assertEquals(10, guardada.getNumeroCuenta().length());
    }

    @Test
    void crearCuentaInicial_sinSaldo_usaElSaldoPorDefecto() {
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(cliente(1L, true)));

        service.crearCuentaInicialParaCliente(1L, null);

        ArgumentCaptor<Cuenta> captor = ArgumentCaptor.forClass(Cuenta.class);
        verify(cuentaRepository).save(captor.capture());
        assertEquals(0, new BigDecimal("1000.00").compareTo(captor.getValue().getSaldo()));
    }

    @Test
    void crear_conSaldoNegativo_lanzaConflicto() {
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(cliente(1L, true)));

        assertThrows(ConflictoException.class,
                () -> service.crearCuentaInicialParaCliente(1L, new BigDecimal("-1.00")));
        verify(cuentaRepository, never()).save(any());
    }

    @Test
    void crear_clienteInactivo_lanzaConflicto() {
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(cliente(1L, false)));

        assertThrows(ConflictoException.class,
                () -> service.crearCuentaInicialParaCliente(1L, new BigDecimal("100.00")));
    }

    @Test
    void crear_clienteInexistente_lanzaRecursoNoEncontrado() {
        when(clienteRepository.findById(9L)).thenReturn(Optional.empty());

        assertThrows(RecursoNoEncontradoException.class,
                () -> service.crearCuentaInicialParaCliente(9L, null));
    }

    @Test
    void crear_reintentaSiElNumeroYaExiste() {
        when(clienteRepository.findById(1L)).thenReturn(Optional.of(cliente(1L, true)));
        when(cuentaRepository.existsByNumeroCuenta(anyString())).thenReturn(true, false);

        service.crearCuentaInicialParaCliente(1L, new BigDecimal("100.00"));

        verify(cuentaRepository, times(2)).existsByNumeroCuenta(anyString());
        verify(cuentaRepository).save(any());
    }

    // ---------- consultas ----------

    @Test
    void consultarPorCliente_devuelveListaMapeada() {
        when(cuentaRepository.findByClienteId(1L)).thenReturn(List.of(new Cuenta(), new Cuenta()));

        List<CuentaResponse> res = service.consultarPorCliente(1L);

        assertEquals(1, res.size()); // mapper stub devuelve lista de 1
        verify(cuentaMapper).toResponseList(any());
    }

    @Test
    void consultarSaldo_devuelveNumeroYSaldo() {
        when(cuentaRepository.findByNumeroCuenta("123"))
                .thenReturn(Optional.of(cuenta("123", cliente(1L, true), "750.00", EstatusCuenta.ACTIVA)));

        SaldoResponse res = service.consultarSaldo("123");

        assertEquals("123", res.getNumeroCuenta());
        assertEquals(0, new BigDecimal("750.00").compareTo(res.getSaldo()));
    }

    @Test
    void consultarSaldo_cuentaInexistente_lanza() {
        when(cuentaRepository.findByNumeroCuenta("x")).thenReturn(Optional.empty());

        assertThrows(RecursoNoEncontradoException.class, () -> service.consultarSaldo("x"));
    }

    // ---------- actualizarParcial ----------

    @Test
    void actualizarParcial_reactivarConClienteInactivo_lanzaConflicto() {
        Cuenta c = cuenta("123", cliente(1L, false), "0", EstatusCuenta.INACTIVA);
        when(cuentaRepository.findByNumeroCuenta("123")).thenReturn(Optional.of(c));
        CuentaUpdateRequest req = new CuentaUpdateRequest();
        req.setEstatus(EstatusCuenta.ACTIVA);

        assertThrows(ConflictoException.class, () -> service.actualizarParcial("123", req));
        verify(cuentaRepository, never()).save(any());
    }

    @Test
    void actualizarParcial_inactivar_guardaYMapea() {
        Cuenta c = cuenta("123", cliente(1L, true), "0", EstatusCuenta.ACTIVA);
        when(cuentaRepository.findByNumeroCuenta("123")).thenReturn(Optional.of(c));
        CuentaUpdateRequest req = new CuentaUpdateRequest();
        req.setEstatus(EstatusCuenta.INACTIVA);

        service.actualizarParcial("123", req);

        assertEquals(EstatusCuenta.INACTIVA, c.getEstatus());
        verify(cuentaRepository).save(c);
    }

    // ---------- inactivar ----------

    @Test
    void inactivarCuentasDeCliente_poneTodasInactivas() {
        Cuenta a = cuenta("1", cliente(1L, true), "0", EstatusCuenta.ACTIVA);
        Cuenta b = cuenta("2", cliente(1L, true), "0", EstatusCuenta.ACTIVA);
        when(cuentaRepository.findByClienteId(1L)).thenReturn(List.of(a, b));

        service.inactivarCuentasDeCliente(1L);

        assertEquals(EstatusCuenta.INACTIVA, a.getEstatus());
        assertEquals(EstatusCuenta.INACTIVA, b.getEstatus());
        verify(cuentaRepository).saveAll(List.of(a, b));
    }

    // ---------- buscar ----------

    @Test
    @SuppressWarnings("unchecked")
    void buscar_sinFiltros_usaFiltroPorDefectoYMapea() {
        when(cuentaRepository.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(new Cuenta())));
        CuentaFiltroRequest filtro = new CuentaFiltroRequest();
        filtro.setPage(0);
        filtro.setSize(10);

        List<CuentaResponse> res = service.buscar(filtro);

        assertEquals(1, res.size());
        verify(cuentaRepository).findAll(any(Specification.class), any(Pageable.class));
    }

    @Test
    @SuppressWarnings("unchecked")
    void buscar_conFiltroDeEstatus_mapea() {
        when(cuentaRepository.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(new Cuenta(), new Cuenta())));
        CuentaFiltroRequest filtro = new CuentaFiltroRequest();
        filtro.setEstatus(EstatusCuenta.ACTIVA);
        filtro.setPage(0);
        filtro.setSize(5);

        service.buscar(filtro);

        verify(cuentaMapper).toResponseList(any());
    }
}
