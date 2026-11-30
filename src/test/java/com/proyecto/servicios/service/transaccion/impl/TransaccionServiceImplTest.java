package com.proyecto.servicios.service.transaccion.impl;
import com.proyecto.servicios.service.auth.CorreoService;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.catalogo.EstadoTransaccion;
import com.proyecto.servicios.catalogo.EstatusCuenta;
import com.proyecto.servicios.client.gestopago.GestoPagoTxGateway;
import com.proyecto.servicios.client.gestopago.GestoPagoTxGateway.ResultadoProveedor;
import com.proyecto.servicios.entity.mongo.ProductoDocument;
import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.transaccion.Transaccion;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.OperacionNoAutorizadaException;
import com.proyecto.servicios.exception.ProveedorNoDisponibleException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.model.gestopago.SendTxRespuestaXml;
import com.proyecto.servicios.model.transaccion.request.TransaccionRequest;
import com.proyecto.servicios.model.transaccion.response.TransaccionResponse;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.repositories.onboarding.CuentaRepository;
import com.proyecto.servicios.repositories.transaccion.TransaccionRepository;
import com.proyecto.servicios.service.CatalogoProductosService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class TransaccionServiceImplTest {

    @Mock private ClienteRepository clienteRepository;
    @Mock private CuentaRepository cuentaRepository;
    @Mock private TransaccionRepository transaccionRepository;
    @Mock private CatalogoProductosService catalogoProductosService;
    @Mock private RegistroSaldoService registroSaldo;
    @Mock private GestoPagoTxGateway gateway;
    @Mock private CorreoService correoService;

    private TransaccionServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new TransaccionServiceImpl(
                clienteRepository, cuentaRepository, transaccionRepository,
                catalogoProductosService, registroSaldo, gateway, new ObjectMapper(),
                "083", "America/Mexico_City",
                new BigDecimal("5000.00"), new BigDecimal("20000.00"), 30, correoService);
    }

    // -------- helpers --------

    private Cliente cliente(long id, String correo, boolean activo) {
        Cliente c = new Cliente();
        c.setId(id);
        c.setCorreo(correo);
        c.setActivo(activo);
        return c;
    }

    private Cuenta cuenta(long id, String numero, Cliente dueno, String saldo, EstatusCuenta estatus) {
        Cuenta c = new Cuenta();
        c.setId(id);
        c.setNumeroCuenta(numero);
        c.setCliente(dueno);
        c.setSaldo(new BigDecimal(saldo));
        c.setEstatus(estatus);
        return c;
    }

    private ProductoDocument recarga() {
        ProductoDocument p = new ProductoDocument();
        p.setIdServicio(2284);
        p.setIdProducto(14293);
        p.setTipoFront(1);
        p.setIdCatTipoServicio(5);
        p.setPrecio(50.0);
        return p;
    }

    private TransaccionRequest request(String key, String numeroCuenta) {
        TransaccionRequest r = new TransaccionRequest();
        r.setIdempotencyKey(key);
        r.setNumeroCuenta(numeroCuenta);
        r.setIdServicio(2284);
        r.setIdProducto(14293);
        r.setMonto(new BigDecimal("50.00"));
        r.setTelefono("5512345678");
        return r;
    }

    private Transaccion tx(long id, Cuenta cuenta, EstadoTransaccion estado) {
        Transaccion t = new Transaccion();
        t.setId(id);
        t.setReferenciaOperacion("REF123456789");
        t.setIdempotencyKey("k1");
        t.setCuenta(cuenta);
        t.setIdServicio(2284);
        t.setIdProducto(14293);
        t.setMonto(new BigDecimal("50.00"));
        t.setEstado(estado);
        t.setPayloadEnviado("{}");
        return t;
    }

    private SendTxRespuestaXml xml(String numAut) {
        SendTxRespuestaXml x = new SendTxRespuestaXml();
        x.setNumAutorizacion(numAut);
        x.setCodigoMensaje("00");
        x.setMensaje("ok");
        return x;
    }

    /** Deja listo el camino feliz hasta justo antes de enviar al proveedor. */
    private Transaccion prepararFlujoFeliz() {
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "1000.00", EstatusCuenta.ACTIVA);
        Transaccion apartada = tx(100L, cu, EstadoTransaccion.PENDIENTE);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("1371630624")).thenReturn(Optional.of(cu));
        when(catalogoProductosService.consultar()).thenReturn(List.of(recarga()));
        when(transaccionRepository.findByIdempotencyKey(anyString())).thenReturn(Optional.empty());
        when(transaccionRepository.findByCuenta_IdAndEstadoInAndFechaCreacionAfter(anyLong(), anyList(), any()))
                .thenReturn(List.of());
        when(transaccionRepository.existsByCuenta_IdAndIdProductoAndMontoAndEstadoInAndFechaCreacionAfter(
                anyLong(), anyInt(), any(), anyList(), any())).thenReturn(false);
        when(transaccionRepository.existsByReferenciaOperacion(anyString())).thenReturn(false);
        when(registroSaldo.apartarSaldo(any(), eq(10L))).thenReturn(Optional.of(apartada));
        return apartada;
    }

    // -------- idempotencia --------

    @Test
    void pagar_idempotente_devuelveLaOperacionAplicadaSinReenviar() {
        Cuenta cu = cuenta(10L, "1371630624", cliente(1L, "juan@example.com", true), "950.00", EstatusCuenta.ACTIVA);
        Transaccion previa = tx(100L, cu, EstadoTransaccion.APLICADA);
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.of(previa));

        TransaccionResponse res = service.pagar("juan@example.com", request("k1", "1371630624"));

        assertEquals(EstadoTransaccion.APLICADA, res.estado());
        verify(gateway, never()).enviar(any());
        verify(registroSaldo, never()).apartarSaldo(any(), any());
    }

    @Test
    void pagar_idempotente_siFueRechazada_devuelveComprobanteRechazado() {
        Cuenta cu = cuenta(10L, "c", cliente(1L, "juan@example.com", true), "0", EstatusCuenta.ACTIVA);
        when(transaccionRepository.findByIdempotencyKey("k1"))
                .thenReturn(Optional.of(tx(100L, cu, EstadoTransaccion.RECHAZADA)));

        TransaccionResponse res = service.pagar("juan@example.com", request("k1", "c"));

        assertEquals(EstadoTransaccion.RECHAZADA, res.estado());
        verify(gateway, never()).enviar(any());
    }

    @Test
    void pagar_idempotente_siNoFueEnviada_vuelveALanzarProveedorNoDisponible() {
        Cuenta cu = cuenta(10L, "c", cliente(1L, "juan@example.com", true), "0", EstatusCuenta.ACTIVA);
        when(transaccionRepository.findByIdempotencyKey("k1"))
                .thenReturn(Optional.of(tx(100L, cu, EstadoTransaccion.NO_ENVIADA)));

        assertThrows(ProveedorNoDisponibleException.class,
                () -> service.pagar("juan@example.com", request("k1", "c")));
    }

    // -------- camino feliz y resoluciones del proveedor --------

    @Test
    void pagar_aprobada_devuelveAplicada() {
        Transaccion apartada = prepararFlujoFeliz();
        when(gateway.enviar(any())).thenReturn(new ResultadoProveedor(xml("12345"), "<xml/>", null, true));
        when(registroSaldo.aplicar(eq(100L), any()))
                .thenReturn(tx(100L, apartada.getCuenta(), EstadoTransaccion.APLICADA));

        TransaccionResponse res = service.pagar("juan@example.com", request("k1", "1371630624"));

        assertEquals(EstadoTransaccion.APLICADA, res.estado());
        verify(registroSaldo).aplicar(eq(100L), any());
    }

    @Test
    void pagar_rechazadaPorProveedor_devuelveSaldoYComprobante() {
        Transaccion apartada = prepararFlujoFeliz();
        when(gateway.enviar(any())).thenReturn(new ResultadoProveedor(xml("-1"), "<xml/>", null, true));
        when(registroSaldo.devolver(eq(100L), any(), eq(EstadoTransaccion.RECHAZADA)))
                .thenReturn(tx(100L, apartada.getCuenta(), EstadoTransaccion.RECHAZADA));

        TransaccionResponse res = service.pagar("juan@example.com", request("k1", "1371630624"));

        assertEquals(EstadoTransaccion.RECHAZADA, res.estado());
        verify(registroSaldo).devolver(eq(100L), any(), eq(EstadoTransaccion.RECHAZADA));
    }

    @Test
    void pagar_sinRespuesta_quedaEnConfirmacion() {
        Transaccion apartada = prepararFlujoFeliz();
        when(gateway.enviar(any())).thenReturn(new ResultadoProveedor(null, "<xml/>", "sin respuesta", true));
        when(registroSaldo.marcarEnConfirmacion(eq(100L), any()))
                .thenReturn(tx(100L, apartada.getCuenta(), EstadoTransaccion.EN_CONFIRMACION));

        TransaccionResponse res = service.pagar("juan@example.com", request("k1", "1371630624"));

        assertEquals(EstadoTransaccion.EN_CONFIRMACION, res.estado());
    }

    @Test
    void pagar_noEnviada_devuelveSaldoYLanzaProveedorNoDisponible() {
        prepararFlujoFeliz();
        when(gateway.enviar(any())).thenReturn(new ResultadoProveedor(null, null, "caido", false));

        assertThrows(ProveedorNoDisponibleException.class,
                () -> service.pagar("juan@example.com", request("k1", "1371630624")));
        verify(registroSaldo).devolver(eq(100L), any(), eq(EstadoTransaccion.NO_ENVIADA));
    }

    // -------- validaciones --------

    @Test
    void pagar_clienteNoEncontrado_lanzaNoAutorizada() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        when(clienteRepository.findByCorreo("x@x.com")).thenReturn(Optional.empty());

        assertThrows(OperacionNoAutorizadaException.class,
                () -> service.pagar("x@x.com", request("k1", "c")));
    }

    @Test
    void pagar_cuentaNoEncontrada_lanzaRecursoNoEncontrado() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        when(clienteRepository.findByCorreo("juan@example.com"))
                .thenReturn(Optional.of(cliente(1L, "juan@example.com", true)));
        when(cuentaRepository.findByNumeroCuenta("c")).thenReturn(Optional.empty());

        assertThrows(RecursoNoEncontradoException.class,
                () -> service.pagar("juan@example.com", request("k1", "c")));
    }

    @Test
    void pagar_cuentaDeOtroCliente_lanzaNoAutorizada() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente sesion = cliente(1L, "juan@example.com", true);
        Cliente otro = cliente(2L, "otro@example.com", true);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(sesion));
        when(cuentaRepository.findByNumeroCuenta("c"))
                .thenReturn(Optional.of(cuenta(10L, "c", otro, "1000.00", EstatusCuenta.ACTIVA)));

        assertThrows(OperacionNoAutorizadaException.class,
                () -> service.pagar("juan@example.com", request("k1", "c")));
    }

    @Test
    void pagar_cuentaInactiva_lanzaNoAutorizada() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente cl = cliente(1L, "juan@example.com", true);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("c"))
                .thenReturn(Optional.of(cuenta(10L, "c", cl, "1000.00", EstatusCuenta.INACTIVA)));

        assertThrows(OperacionNoAutorizadaException.class,
                () -> service.pagar("juan@example.com", request("k1", "c")));
    }

    @Test
    void pagar_montoExcedeMaximo_lanzaReglaNegocio() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "100000.00", EstatusCuenta.ACTIVA);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("1371630624")).thenReturn(Optional.of(cu));
        ProductoDocument p = recarga();
        p.setPrecio(9999.0);
        when(catalogoProductosService.consultar()).thenReturn(List.of(p));
        TransaccionRequest req = request("k1", "1371630624");
        req.setMonto(new BigDecimal("9999.00")); // > 5000 maximo

        assertThrows(ReglaNegocioException.class,
                () -> service.pagar("juan@example.com", req));
    }

    @Test
    void pagar_productoFueraDeCatalogo_lanzaRecursoNoEncontrado() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "1000.00", EstatusCuenta.ACTIVA);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("1371630624")).thenReturn(Optional.of(cu));
        when(catalogoProductosService.consultar()).thenReturn(List.of()); // vacio

        assertThrows(RecursoNoEncontradoException.class,
                () -> service.pagar("juan@example.com", request("k1", "1371630624")));
    }

    @Test
    void pagar_montoDistintoAlPrecioDeRecarga_lanzaReglaNegocio() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "1000.00", EstatusCuenta.ACTIVA);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("1371630624")).thenReturn(Optional.of(cu));
        ProductoDocument p = recarga();
        p.setPrecio(60.0); // precio != monto(50)
        when(catalogoProductosService.consultar()).thenReturn(List.of(p));

        assertThrows(ReglaNegocioException.class,
                () -> service.pagar("juan@example.com", request("k1", "1371630624")));
    }

    @Test
    void pagar_saldoInsuficiente_lanzaConflicto() {
        prepararFlujoFeliz();
        when(registroSaldo.apartarSaldo(any(), eq(10L))).thenReturn(Optional.empty());

        assertThrows(ConflictoException.class,
                () -> service.pagar("juan@example.com", request("k1", "1371630624")));
        verify(gateway, never()).enviar(any());
    }

    @Test
    void pagar_catalogoNoDisponible_lanzaProveedorNoDisponible() {
        when(transaccionRepository.findByIdempotencyKey("k1")).thenReturn(Optional.empty());
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "1000.00", EstatusCuenta.ACTIVA);
        when(clienteRepository.findByCorreo("juan@example.com")).thenReturn(Optional.of(cl));
        when(cuentaRepository.findByNumeroCuenta("1371630624")).thenReturn(Optional.of(cu));
        when(catalogoProductosService.consultar()).thenThrow(new RuntimeException("mongo down"));

        assertThrows(ProveedorNoDisponibleException.class,
                () -> service.pagar("juan@example.com", request("k1", "1371630624")));
    }

    // -------- consultar --------

    @Test
    void consultar_delPropioCliente_devuelveEstado() {
        Cliente cl = cliente(1L, "juan@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", cl, "950.00", EstatusCuenta.ACTIVA);
        when(transaccionRepository.findByReferenciaOperacion("REF123456789"))
                .thenReturn(Optional.of(tx(100L, cu, EstadoTransaccion.EN_CONFIRMACION)));

        TransaccionResponse res = service.consultar("juan@example.com", "REF123456789");

        assertEquals(EstadoTransaccion.EN_CONFIRMACION, res.estado());
        assertEquals("1371630624", res.numeroCuenta());
    }

    @Test
    void consultar_deOtroCliente_lanzaNoAutorizada() {
        Cliente otro = cliente(2L, "otro@example.com", true);
        Cuenta cu = cuenta(10L, "1371630624", otro, "0", EstatusCuenta.ACTIVA);
        when(transaccionRepository.findByReferenciaOperacion("REF123456789"))
                .thenReturn(Optional.of(tx(100L, cu, EstadoTransaccion.APLICADA)));

        assertThrows(OperacionNoAutorizadaException.class,
                () -> service.consultar("juan@example.com", "REF123456789"));
    }

    @Test
    void consultar_inexistente_lanzaRecursoNoEncontrado() {
        when(transaccionRepository.findByReferenciaOperacion("NADA")).thenReturn(Optional.empty());

        assertThrows(RecursoNoEncontradoException.class,
                () -> service.consultar("juan@example.com", "NADA"));
    }
    @Test
    void historial_devuelveTodasLasOperacionesMapeadas() {
        Cuenta cu = cuenta(10L, "1371630624", cliente(1L, "juan@example.com", true), "950.00", EstatusCuenta.ACTIVA);
        when(transaccionRepository.findByCuenta_Cliente_CorreoOrderByFechaCreacionDesc(
                eq("juan@example.com"), any()))
                .thenReturn(List.of(
                        tx(100L, cu, EstadoTransaccion.APLICADA),
                        tx(101L, cu, EstadoTransaccion.RECHAZADA),
                        tx(102L, cu, EstadoTransaccion.EN_CONFIRMACION)));

        List<TransaccionResponse> res = service.historial("juan@example.com", 0, 10);

        assertEquals(3, res.size());
        assertEquals(EstadoTransaccion.APLICADA, res.get(0).estado());
        assertEquals(EstadoTransaccion.RECHAZADA, res.get(1).estado());
        assertEquals(EstadoTransaccion.EN_CONFIRMACION, res.get(2).estado());
    }
}
