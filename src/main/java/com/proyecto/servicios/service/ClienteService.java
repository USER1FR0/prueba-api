package com.proyecto.servicios.service;

import com.proyecto.servicios.model.onboarding.request.ClienteFiltroRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteRequest;
import com.proyecto.servicios.model.onboarding.request.ClienteUpdateRequest;
import com.proyecto.servicios.model.onboarding.response.ClienteResponse;

import java.util.List;

public interface ClienteService {

    ClienteResponse registrar(ClienteRequest request);

    /** Perfil del cliente autenticado (resuelto por su correo). */
    ClienteResponse consultarPorCorreo(String correo);

    /** Verifica si correo/CURP/RFC estan libres (para validacion por paso en el registro). */
    com.proyecto.servicios.model.onboarding.response.DisponibilidadResponse disponibilidad(
            String correo, String curp, String rfc);

    /** Busqueda unica con filtros combinables (ver ClienteSpecifications). */
    List<ClienteResponse> buscar(ClienteFiltroRequest filtro);

    ClienteResponse actualizarParcial(ClienteUpdateRequest request);

    /** Autoedicion del cliente autenticado: solo datos basicos. No toca correo, CURP, RFC ni saldo. */
    ClienteResponse actualizarMiPerfil(String correo, ClienteUpdateRequest request);

    void bajaLogica(Long id);
}
