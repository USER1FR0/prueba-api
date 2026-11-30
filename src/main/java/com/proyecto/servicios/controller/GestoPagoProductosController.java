package com.proyecto.servicios.controller;

import com.proyecto.servicios.entity.mongo.ProductoDocument;
import com.proyecto.servicios.service.CatalogoProductosService;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.CacheControl;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import com.proyecto.servicios.model.catalogo.response.CatalogoPaginaResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

import java.util.List;
import java.util.Map;

@RestController
@Tag(name = "Catalogo de Productos", description = "Sincronizacion y consulta del catalogo de productos GestoPago (almacenado en MongoDB).")
public class GestoPagoProductosController {

    private final CatalogoProductosService catalogoProductosService;

    public GestoPagoProductosController(CatalogoProductosService catalogoProductosService) {
        this.catalogoProductosService = catalogoProductosService;
    }

    @Operation(summary = "Sincronizar catalogo", description = "Trae el catalogo desde GestoPago y lo guarda en Mongo.")
    @PostMapping(value = "/productos/sincronizar", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<Map<String, Object>> sincronizar() {
        long total = catalogoProductosService.sincronizar();
        Map<String, Object> respuesta = Map.of(
                "mensaje", "Sincronizacion completada",
                "totalProductos", total);
        return new ResponseEntity<>(respuesta, HttpStatus.OK);
    }

    @Operation(summary = "Consultar catalogo",
            description = "Sin parametros devuelve el catalogo completo. Con page y perPage devuelve una pagina "
                    + "{items, page, perPage, total, totalPaginas, hayMas}.")
    @GetMapping(value = "/productos", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<?> consultar(
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer perPage) {
        if (page == null && perPage == null) {
            return new ResponseEntity<>(catalogoProductosService.consultar(), HttpStatus.OK);
        }
        CatalogoPaginaResponse pagina = catalogoProductosService.consultarPaginado(
                page != null ? page : 0,
                perPage != null ? perPage : 20);
        return new ResponseEntity<>(pagina, HttpStatus.OK);
    }
    private static final String IMG_BASE =
            "https://gestopago.portalventas.net/sistema/images/gestopago/servicios/";

    @Operation(summary = "Imagen del servicio",
            description = "Proxy de la imagen del servicio en GestoPago (evita CORS en web). Publico.")
    @GetMapping(value = "/productos/imagen/{idServicio}", produces = MediaType.IMAGE_PNG_VALUE)
    public ResponseEntity<?> imagen(@PathVariable int idServicio) {
        try {
            HttpClient http = HttpClient.newBuilder()
                    .connectTimeout(Duration.ofSeconds(5)).build();
            HttpRequest req = HttpRequest.newBuilder()
                    .uri(URI.create(IMG_BASE + idServicio + ".png"))
                    .timeout(Duration.ofSeconds(8)).GET().build();
            HttpResponse<byte[]> res = http.send(req, HttpResponse.BodyHandlers.ofByteArray());
            if (res.statusCode() != 200 || res.body() == null || res.body().length == 0) {
                return ResponseEntity.notFound().build();
            }
            return ResponseEntity.ok()
                    .contentType(MediaType.IMAGE_PNG)
                    .cacheControl(CacheControl.maxAge(Duration.ofDays(7)).cachePublic())
                    .body(new ByteArrayResource(res.body()));
        } catch (Exception e) {
            return ResponseEntity.notFound().build();
        }
    }
}
