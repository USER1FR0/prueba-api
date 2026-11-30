package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.common.ApiResponse;
import com.proyecto.servicios.model.onboarding.response.CodigoPostalResponse;
import com.proyecto.servicios.service.postal.CodigoPostalService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/codigos-postales")
@Tag(name = "Codigos Postales", description = "Autollenado de domicilio por codigo postal (Postali). Publico para el registro.")
public class CodigoPostalController {

    private final CodigoPostalService codigoPostalService;

    public CodigoPostalController(CodigoPostalService codigoPostalService) {
        this.codigoPostalService = codigoPostalService;
    }

    @Operation(summary = "Consultar codigo postal",
            description = "Devuelve estado, municipio y colonias de un CP mexicano para autollenar el domicilio.")
    @GetMapping("/{cp}")
    public ResponseEntity<ApiResponse<CodigoPostalResponse>> consultar(@PathVariable String cp) {
        return ResponseEntity.ok(ApiResponse.ok(codigoPostalService.consultar(cp)));
    }
}
