package com.proyecto.servicios.service;

import com.proyecto.servicios.entity.mongo.ProductoDocument;

import java.util.List;

public interface CatalogoProductosService {

    long sincronizar();

    List<ProductoDocument> consultar();

    com.proyecto.servicios.model.catalogo.response.CatalogoPaginaResponse consultarPaginado(int page, int perPage);
}
