package com.proyecto.servicios.client.postal;

import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

/**
 * Consulta de codigos postales de Mexico via Postali (https://postali.app).
 * API gratuita, sin API key ni registro. Fuente: Sepomex.
 */
@FeignClient(name = "postali", url = "${postali.url}")
public interface PostaliClient {

    @GetMapping("/api/v1/mx/cp/{cp}")
    PostaliResponse infoCp(@PathVariable("cp") String cp);
}
