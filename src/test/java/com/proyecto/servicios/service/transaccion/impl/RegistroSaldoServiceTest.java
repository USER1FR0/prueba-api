package com.proyecto.servicios.service.transaccion.impl;

import com.proyecto.servicios.catalogo.EstadoTransaccion;
import com.proyecto.servicios.client.gestopago.GestoPagoTxGateway.ResultadoProveedor;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.transaccion.Transaccion;
import com.proyecto.servicios.model.gestopago.SendTxRespuestaXml;
import com.proyecto.servicios.repositories.onboarding.CuentaRepository;
import com.proyecto.servicios.repositories.transaccion.TransaccionRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RegistroSaldoServiceTest {

    @Mock
    private CuentaRepository cuentaRepository;
    @Mock
    private TransaccionRepository transaccionRepository;
    @InjectMocks
    private RegistroSaldoService service;

    private Cuenta cuenta(long id, String saldo) {
        Cuenta c = new Cuenta();
        c.setId(id);
        c.setSaldo(new BigDecimal(saldo));
        return c;
    }

    private Transaccion tx(String ref, String monto, EstadoTransaccion estado, Cuenta cuenta) {
        Transaccion t = new Transaccion();
        t.setId(100L);
        t.setReferenciaOperacion(ref);
        t.setMonto(new BigDecimal(monto));
        t.setEstado(estado);
        t.setCuenta(cuenta);
        return t;
    }

    private SendTxRespuestaXml xml(String numAut, String codigo, String mensaje) {
        SendTxRespuestaXml x = new SendTxRespuestaXml();
        x.setNumAutorizacion(numAut);
        x.setCodigoMensaje(codigo);
        x.setMensaje(mensaje);
        return x;
    }

    // ---------- apartarSaldo ----------

    @Test
    void apartarSaldo_conSaldoSuficiente_descuentaYRegistraPendiente() {
        Cuenta c = cuenta(1L, "1000.00");
        Transaccion nueva = tx("REF1", "50.00", null, null);
        when(cuentaRepository.findById(1L)).thenReturn(Optional.of(c));
        when(transaccionRepository.save(any())).thenAnswer(i -> i.getArgument(0));

        Optional<Transaccion> res = service.apartarSaldo(nueva, 1L);

        assertTrue(res.isPresent());
        assertEquals(EstadoTransaccion.PENDIENTE, res.get().getEstado());
        assertEquals(0, new BigDecimal("950.00").compareTo(c.getSaldo()));
        assertSame(c, nueva.getCuenta());
        verify(cuentaRepository).save(c);
    }

    @Test
    void apartarSaldo_sinSaldoSuficiente_noDescuentaNiRegistra() {
        Cuenta c = cuenta(1L, "30.00");
        Transaccion nueva = tx("REF1", "50.00", null, null);
        when(cuentaRepository.findById(1L)).thenReturn(Optional.of(c));

        Optional<Transaccion> res = service.apartarSaldo(nueva, 1L);

        assertTrue(res.isEmpty());
        assertEquals(0, new BigDecimal("30.00").compareTo(c.getSaldo()));
        verify(cuentaRepository, never()).save(any());
        verify(transaccionRepository, never()).save(any());
    }

    @Test
    void apartarSaldo_cuentaInexistente_lanza() {
        when(cuentaRepository.findById(9L)).thenReturn(Optional.empty());
        assertThrows(IllegalStateException.class,
                () -> service.apartarSaldo(tx("R", "10.00", null, null), 9L));
    }

    // ---------- aplicar ----------

    @Test
    void aplicar_marcaAplicadaYGuardaAutorizacion() {
        Transaccion t = tx("REF2", "50.00", EstadoTransaccion.PENDIENTE, cuenta(1L, "0"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));
        when(transaccionRepository.save(any())).thenAnswer(i -> i.getArgument(0));
        ResultadoProveedor r = new ResultadoProveedor(xml("12345", "00", "Aprobada"), "<xml/>", null, true);

        Transaccion res = service.aplicar(100L, r);

        assertEquals(EstadoTransaccion.APLICADA, res.getEstado());
        assertEquals("12345", res.getNumAutorizacion());
        assertEquals("00", res.getCodigoProveedor());
        verify(transaccionRepository).save(t);
    }

    @Test
    void aplicar_esIdempotente_siYaEstaAplicada() {
        Transaccion t = tx("REF2", "50.00", EstadoTransaccion.APLICADA, cuenta(1L, "0"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));

        Transaccion res = service.aplicar(100L, new ResultadoProveedor(xml("1", "00", "x"), "c", null, true));

        assertEquals(EstadoTransaccion.APLICADA, res.getEstado());
        verify(transaccionRepository, never()).save(any());
    }

    // ---------- devolver ----------

    @Test
    void devolver_regresaSaldoYMarcaEstadoFinal() {
        Cuenta c = cuenta(1L, "950.00");
        Transaccion t = tx("REF3", "50.00", EstadoTransaccion.PENDIENTE, c);
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));
        when(cuentaRepository.findById(1L)).thenReturn(Optional.of(c));
        when(transaccionRepository.save(any())).thenAnswer(i -> i.getArgument(0));
        ResultadoProveedor r = new ResultadoProveedor(xml("-1", "03", "carrier no responde"), "<xml/>", null, true);

        Transaccion res = service.devolver(100L, r, EstadoTransaccion.RECHAZADA);

        assertEquals(EstadoTransaccion.RECHAZADA, res.getEstado());
        assertEquals(0, new BigDecimal("1000.00").compareTo(c.getSaldo()));
        assertEquals("03", res.getCodigoProveedor());
        verify(cuentaRepository).save(c);
    }

    @Test
    void devolver_noDevuelveDosVeces_siYaEstaRechazada() {
        Transaccion t = tx("REF3", "50.00", EstadoTransaccion.RECHAZADA, cuenta(1L, "1000.00"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));

        Transaccion res = service.devolver(100L, new ResultadoProveedor(null, null, "x", true), EstadoTransaccion.RECHAZADA);

        assertEquals(EstadoTransaccion.RECHAZADA, res.getEstado());
        verify(cuentaRepository, never()).findById(any());
        verify(cuentaRepository, never()).save(any());
    }

    @Test
    void devolver_noRevierteUnaAplicada() {
        Transaccion t = tx("REF3", "50.00", EstadoTransaccion.APLICADA, cuenta(1L, "950.00"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));

        Transaccion res = service.devolver(100L, new ResultadoProveedor(null, null, "x", true), EstadoTransaccion.RECHAZADA);

        assertEquals(EstadoTransaccion.APLICADA, res.getEstado());
        verify(cuentaRepository, never()).save(any());
    }

    @Test
    void devolver_sinRespuesta_guardaTextoDeError() {
        Cuenta c = cuenta(1L, "950.00");
        Transaccion t = tx("REF4", "50.00", EstadoTransaccion.PENDIENTE, c);
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));
        when(cuentaRepository.findById(1L)).thenReturn(Optional.of(c));
        when(transaccionRepository.save(any())).thenAnswer(i -> i.getArgument(0));

        Transaccion res = service.devolver(100L,
                new ResultadoProveedor(null, null, "timeout proveedor", false),
                EstadoTransaccion.NO_ENVIADA);

        assertEquals(EstadoTransaccion.NO_ENVIADA, res.getEstado());
        assertEquals("timeout proveedor", res.getTextoProveedor());
        assertEquals(0, new BigDecimal("1000.00").compareTo(c.getSaldo()));
    }

    // ---------- marcarEnConfirmacion ----------

    @Test
    void marcarEnConfirmacion_desdePendiente_cambiaEstado() {
        Transaccion t = tx("REF5", "50.00", EstadoTransaccion.PENDIENTE, cuenta(1L, "0"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));
        when(transaccionRepository.save(any())).thenAnswer(i -> i.getArgument(0));

        Transaccion res = service.marcarEnConfirmacion(100L,
                new ResultadoProveedor(null, "<xml/>", "sin respuesta", true));

        assertEquals(EstadoTransaccion.EN_CONFIRMACION, res.getEstado());
        verify(transaccionRepository).save(t);
    }

    @Test
    void marcarEnConfirmacion_noAplicaSiNoEstaPendiente() {
        Transaccion t = tx("REF5", "50.00", EstadoTransaccion.APLICADA, cuenta(1L, "0"));
        when(transaccionRepository.findById(100L)).thenReturn(Optional.of(t));

        Transaccion res = service.marcarEnConfirmacion(100L, new ResultadoProveedor(null, null, "x", true));

        assertEquals(EstadoTransaccion.APLICADA, res.getEstado());
        verify(transaccionRepository, never()).save(any());
    }
}
