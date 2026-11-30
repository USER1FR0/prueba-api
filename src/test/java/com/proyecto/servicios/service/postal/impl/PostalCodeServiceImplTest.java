package com.proyecto.servicios.service.postal.impl;

import com.proyecto.servicios.client.postal.ZipcodestackClient;
import com.proyecto.servicios.client.postal.ZipcodestackResponse;
import com.proyecto.servicios.client.postal.ZippopotamClient;
import com.proyecto.servicios.client.postal.ZippopotamResponse;
import com.proyecto.servicios.service.postal.ResultadoValidacionCP;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class PostalCodeServiceImplTest {

    @Mock private ZipcodestackClient zipcodestackClient;
    @Mock private ZippopotamClient zippopotamClient;

    private PostalCodeServiceImpl conKey() {
        return new PostalCodeServiceImpl(zipcodestackClient, zippopotamClient, "API-KEY");
    }

    private PostalCodeServiceImpl sinKey() {
        return new PostalCodeServiceImpl(zipcodestackClient, zippopotamClient, "");
    }

    private ZipcodestackResponse zcResults(String cp, boolean conLocalidad) {
        ZipcodestackResponse r = new ZipcodestackResponse();
        if (conLocalidad) {
            r.setResults(Map.of(cp, List.of(new ZipcodestackResponse.PostalLocation())));
        } else {
            r.setResults(Map.of(cp, List.of()));
        }
        return r;
    }

    private ZippopotamResponse zpPlaces(boolean conLugar) {
        ZippopotamResponse r = new ZippopotamResponse();
        r.setPlaces(conLugar ? List.of(new ZippopotamResponse.Place()) : List.of());
        return r;
    }

    @Test
    void validar_entradaVacia_noVerificable() {
        assertEquals(ResultadoValidacionCP.NO_VERIFICABLE, conKey().validar("", "MX"));
        assertEquals(ResultadoValidacionCP.NO_VERIFICABLE, conKey().validar("37800", ""));
        assertEquals(ResultadoValidacionCP.NO_VERIFICABLE, conKey().validar(null, null));
    }

    @Test
    void validar_conKey_zipcodestackEncuentra_valido() {
        when(zipcodestackClient.buscar(anyString(), anyString())).thenReturn(zcResults("37800", true));
        assertEquals(ResultadoValidacionCP.VALIDO, conKey().validar("37800", "MX"));
    }

    @Test
    void validar_conKey_zipcodestackSinLocalidad_noExiste() {
        when(zipcodestackClient.buscar(anyString(), anyString())).thenReturn(zcResults("00000", false));
        assertEquals(ResultadoValidacionCP.NO_EXISTE, conKey().validar("00000", "MX"));
    }

    @Test
    void validar_conKey_zipcodestackFalla_usaRespaldoZippopotam() {
        when(zipcodestackClient.buscar(anyString(), anyString())).thenThrow(new RuntimeException("down"));
        when(zippopotamClient.buscar(anyString(), anyString())).thenReturn(zpPlaces(true));
        assertEquals(ResultadoValidacionCP.VALIDO, conKey().validar("37800", "MX"));
    }

    @Test
    void validar_sinKey_zippopotamEncuentra_valido() {
        when(zippopotamClient.buscar(anyString(), anyString())).thenReturn(zpPlaces(true));
        assertEquals(ResultadoValidacionCP.VALIDO, sinKey().validar("37800", "MX"));
    }

    @Test
    void validar_sinKey_zippopotamVacio_noExiste() {
        when(zippopotamClient.buscar(anyString(), anyString())).thenReturn(zpPlaces(false));
        assertEquals(ResultadoValidacionCP.NO_EXISTE, sinKey().validar("00000", "MX"));
    }

    @Test
    void validar_sinKey_zippopotam404_noExiste() {
        when(zippopotamClient.buscar(anyString(), anyString()))
                .thenThrow(mock(feign.FeignException.NotFound.class));
        assertEquals(ResultadoValidacionCP.NO_EXISTE, sinKey().validar("00000", "MX"));
    }

    @Test
    void validar_sinKey_zippopotamOtroError_noVerificable() {
        when(zippopotamClient.buscar(anyString(), anyString())).thenThrow(new RuntimeException("timeout"));
        assertEquals(ResultadoValidacionCP.NO_VERIFICABLE, sinKey().validar("37800", "MX"));
    }
}
