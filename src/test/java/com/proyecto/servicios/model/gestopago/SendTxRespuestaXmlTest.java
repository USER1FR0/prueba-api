package com.proyecto.servicios.model.gestopago;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class SendTxRespuestaXmlTest {

    private SendTxRespuestaXml xml(String numAut, String codigo, String mensaje, String idTx) {
        SendTxRespuestaXml x = new SendTxRespuestaXml();
        x.setNumAutorizacion(numAut);
        x.setCodigoMensaje(codigo);
        x.setMensaje(mensaje);
        x.setIdTx(idTx);
        return x;
    }

    @Test
    void aprobada_conAutorizacionPositiva() {
        assertTrue(xml("12345", "00", "ok", null).aprobada());
    }

    @Test
    void noAprobada_conMenosUno() {
        assertFalse(xml("-1", "03", "carrier no responde", null).aprobada());
    }

    @Test
    void noAprobada_conCero() {
        assertFalse(xml("0", "00", "x", null).aprobada());
    }

    @Test
    void noAprobada_conNulo() {
        assertFalse(xml(null, "03", "x", null).aprobada());
    }

    @Test
    void noAprobada_conValorNoNumerico() {
        assertFalse(xml("N/A", "99", "x", null).aprobada());
    }

    @Test
    void aprobada_ignoraEspacios() {
        assertTrue(xml("  789  ", "00", "ok", null).aprobada());
    }

    @Test
    void accesores_recortanEspacios() {
        SendTxRespuestaXml x = xml("  5 ", "  00 ", "  Aprobada ", "  TX9 ");
        assertEquals("5", x.autorizacion());
        assertEquals("00", x.codigo());
        assertEquals("Aprobada", x.texto());
        assertEquals("TX9", x.idTransaccion());
    }

    @Test
    void idTransaccion_nuloSiVacio() {
        assertNull(xml("1", "00", "ok", "   ").idTransaccion());
        assertNull(xml("1", "00", "ok", null).idTransaccion());
    }

    @Test
    void accesores_nulosSiCamposNulos() {
        SendTxRespuestaXml x = xml(null, null, null, null);
        assertNull(x.autorizacion());
        assertNull(x.codigo());
        assertNull(x.texto());
    }
}
