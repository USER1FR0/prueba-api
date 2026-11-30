package com.proyecto.servicios.controller;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.model.catalogo.response.PaisResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Catalogo de paises. Se obtiene de restcountries.com (gratis, sin API key) y se cachea en memoria.
 * Si la API falla, devuelve un listado minimo de respaldo. Publico (lo usa el registro).
 */
@RestController
@Slf4j
@Tag(name = "Catalogos", description = "Catalogos de apoyo (paises, etc.).")
public class PaisesController {

    private static final String URL =
            "https://restcountries.com/v3.1/all?fields=cca2,name,translations";

    private final ObjectMapper objectMapper = new ObjectMapper();
    private volatile List<PaisResponse> cache;
    private volatile List<String> cacheNac;

    @Operation(summary = "Catalogo de paises",
            description = "ISO 3166-1 alpha-2 y nombre en espanol. Fuente: restcountries.com (cacheado).")
    @GetMapping("/api/v1/paises")
    public ResponseEntity<List<PaisResponse>> paises() {
        if (cache == null) {
            synchronized (this) {
                if (cache == null) {
                    cache = cargar();
                }
            }
        }
        return ResponseEntity.ok(cache);
    }

    private List<PaisResponse> cargar() {
        try {
            HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(6)).build();
            HttpRequest req = HttpRequest.newBuilder()
                    .uri(URI.create(URL)).timeout(Duration.ofSeconds(12)).GET().build();
            HttpResponse<String> res = http.send(req, HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() != 200) {
                return fallback();
            }
            JsonNode arr = objectMapper.readTree(res.body());
            List<PaisResponse> lista = new ArrayList<>();
            for (JsonNode n : arr) {
                String iso = n.path("cca2").asText(null);
                if (iso == null || iso.isBlank()) {
                    continue;
                }
                String nombre = n.path("translations").path("spa").path("common").asText(null);
                if (nombre == null || nombre.isBlank()) {
                    nombre = n.path("name").path("common").asText(iso);
                }
                lista.add(new PaisResponse(iso, nombre));
            }
            lista.sort(Comparator.comparing(PaisResponse::nombre, String.CASE_INSENSITIVE_ORDER));
            log.info("Catalogo de paises cargado: {} paises", lista.size());
            return lista.isEmpty() ? fallback() : lista;
        } catch (Exception e) {
            log.warn("No se pudo cargar restcountries ({}); se usa respaldo", e.getClass().getSimpleName());
            return fallback();
        }
    }

    private List<PaisResponse> fallback() {
        return List.of(
                new PaisResponse("MX", "Mexico"),
                new PaisResponse("AR", "Argentina"),
                new PaisResponse("CO", "Colombia"),
                new PaisResponse("CL", "Chile"),
                new PaisResponse("PE", "Peru"),
                new PaisResponse("US", "Estados Unidos"),
                new PaisResponse("ES", "Espana"));
    }
    @Operation(summary = "Catalogo de nacionalidades",
            description = "Gentilicios en espanol (restcountries, demonyms). Publico, para el registro.")
    @GetMapping("/api/v1/nacionalidades")
    public ResponseEntity<List<String>> nacionalidades() {
        if (cacheNac == null) {
            synchronized (this) {
                if (cacheNac == null) {
                    cacheNac = cargarNacionalidades();
                }
            }
        }
        return ResponseEntity.ok(cacheNac);
    }

    private List<String> cargarNacionalidades() {
        try {
            HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(6)).build();
            HttpRequest req = HttpRequest.newBuilder()
                    .uri(URI.create("https://restcountries.com/v3.1/all?fields=demonyms"))
                    .timeout(Duration.ofSeconds(12)).GET().build();
            HttpResponse<String> res = http.send(req, HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() != 200) {
                return nacFallback();
            }
            JsonNode arr = objectMapper.readTree(res.body());
            Set<String> set = new LinkedHashSet<>();
            for (JsonNode n : arr) {
                String g = n.path("demonyms").path("spa").path("m").asText(null);
                if (g != null && !g.isBlank()) {
                    set.add(g.trim());
                }
            }
            List<String> lista = new ArrayList<>(set);
            lista.sort(String.CASE_INSENSITIVE_ORDER);
            return lista.isEmpty() ? nacFallback() : lista;
        } catch (Exception e) {
            log.warn("No se pudo cargar nacionalidades ({}); respaldo", e.getClass().getSimpleName());
            return nacFallback();
        }
    }

    private List<String> nacFallback() {
        return List.of("Mexicano", "Argentino", "Colombiano", "Chileno", "Peruano",
                "Estadounidense", "Espanol", "Brasileno", "Canadiense", "Venezolano");
    }
}
