package com.proyecto.servicios.service.transaccion;

import com.proyecto.servicios.model.transaccion.request.TransaccionRequest;
import com.proyecto.servicios.model.transaccion.response.TransaccionResponse;

import java.util.List;

public interface TransaccionService {

    /** Ejecuta un pago/recarga para el cliente autenticado. */
    TransaccionResponse pagar(String correoAutenticado, TransaccionRequest request);

    /** Consulta el estado de una operacion (solo del propio cliente). */
    TransaccionResponse consultar(String correoAutenticado, String referenciaOperacion);

    /** Historial de TODAS las operaciones del cliente autenticado, paginado y cronologico (recientes primero). */
    List<TransaccionResponse> historial(String correoAutenticado, Integer page, Integer size);

    /** Historial de un cliente (uso del ejecutivo/ADMIN). */
    List<TransaccionResponse> historialDeCliente(Long clienteId, Integer page, Integer size);
}
