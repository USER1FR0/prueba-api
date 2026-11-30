package com.proyecto.servicios.service.postal;

import com.proyecto.servicios.model.onboarding.response.CodigoPostalResponse;

public interface CodigoPostalService {
    /** Consulta estado/municipio/colonias de un codigo postal mexicano. */
    CodigoPostalResponse consultar(String codigoPostal);
}
