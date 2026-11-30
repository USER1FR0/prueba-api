package com.proyecto.servicios.model.catalogo.response;

import com.proyecto.servicios.entity.mongo.ProductoDocument;
import io.swagger.v3.oas.annotations.media.Schema;

import java.util.List;

/** Pagina del catalogo de productos. */
@Schema(description = "Pagina de productos del catalogo")
public record CatalogoPaginaResponse(
        List<ProductoDocument> items,
        int page,
        int perPage,
        long total,
        int totalPaginas,
        boolean hayMas) {
}
