package com.proyecto.servicios.service.postal.impl;

import com.proyecto.servicios.client.postal.PostaliClient;
import com.proyecto.servicios.client.postal.PostaliResponse;
import com.proyecto.servicios.exception.ProveedorNoDisponibleException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.model.onboarding.response.CodigoPostalResponse;
import com.proyecto.servicios.service.postal.CodigoPostalService;
import feign.FeignException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Autollenado de domicilio por codigo postal usando Postali (API gratuita, sin token).
 * CP inexistente -> 404; API caida -> 503.
 */
@Service
@Slf4j
public class CodigoPostalServiceImpl implements CodigoPostalService {

    private final PostaliClient client;

    public CodigoPostalServiceImpl(PostaliClient client) {
        this.client = client;
    }

    @Override
    public CodigoPostalResponse consultar(String codigoPostal) {
        String cp = codigoPostal == null ? "" : codigoPostal.trim();
        if (cp.length() != 5 || !cp.chars().allMatch(Character::isDigit)) {
            throw new RecursoNoEncontradoException("El codigo postal debe tener 5 digitos.");
        }
        try {
            PostaliResponse r = client.infoCp(cp);
            if (r == null || r.getEstado() == null) {
                throw new RecursoNoEncontradoException("El codigo postal " + cp + " no existe.");
            }

            // Deduplicar (ignorando mayus/espacios) y ordenar alfabeticamente para
            // reducir ruido cuando un CP trae muchas colonias.
            Set<String> vistas = new LinkedHashSet<>();
            List<String> colonias = new ArrayList<>();
            String ciudad = null;
            if (r.getAsentamientos() != null) {
                for (PostaliResponse.Asentamiento a : r.getAsentamientos()) {
                    String nombre = a.getNombre() != null ? a.getNombre().trim() : null;
                    if (nombre != null && !nombre.isEmpty() && vistas.add(nombre.toLowerCase())) {
                        colonias.add(nombre);
                    }
                    if (ciudad == null && a.getCiudad() != null && !a.getCiudad().isBlank()) {
                        ciudad = a.getCiudad().trim();
                    }
                }
            }
            colonias.sort(String.CASE_INSENSITIVE_ORDER);

            return new CodigoPostalResponse(
                    r.getCp() != null ? r.getCp() : cp,
                    r.getEstado(),
                    r.getMunicipio(),
                    ciudad != null ? ciudad : r.getMunicipio(),
                    "MX",
                    colonias);
        } catch (FeignException.NotFound nf) {
            throw new RecursoNoEncontradoException("El codigo postal " + cp + " no existe.");
        } catch (RecursoNoEncontradoException e) {
            throw e;
        } catch (Exception e) {
            log.error("Postali no disponible para CP {}: {}", cp, e.getClass().getSimpleName());
            throw new ProveedorNoDisponibleException("No se pudo consultar el codigo postal. Intenta mas tarde.");
        }
    }
}
