package com.proyecto.servicios.repositories.transaccion;

import com.proyecto.servicios.catalogo.EstadoTransaccion;
import com.proyecto.servicios.entity.transaccion.Transaccion;
import org.springframework.data.jpa.repository.JpaRepository;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface TransaccionRepository extends JpaRepository<Transaccion, Long> {

    Optional<Transaccion> findByIdempotencyKey(String idempotencyKey);

    Optional<Transaccion> findByReferenciaOperacion(String referenciaOperacion);

    boolean existsByReferenciaOperacion(String referenciaOperacion);

    /** Ventana anti-duplicado: misma cuenta+producto+monto en operaciones recientes no finalizadas en rechazo. */
    boolean existsByCuenta_IdAndIdProductoAndMontoAndEstadoInAndFechaCreacionAfter(
            Long cuentaId, Integer idProducto, BigDecimal monto,
            List<EstadoTransaccion> estados, LocalDateTime desde);

    /** Suma de montos aplicados o en vuelo de una cuenta desde una fecha (tope diario). */
    List<Transaccion> findByCuenta_IdAndEstadoInAndFechaCreacionAfter(
            Long cuentaId, List<EstadoTransaccion> estados, LocalDateTime desde);

    /** Historial: operaciones exitosas (APLICADA) de un cliente, por correo, mas recientes primero. */
    java.util.List<Transaccion> findByCuenta_Cliente_CorreoAndEstadoOrderByFechaCreacionDesc(
            String correo, EstadoTransaccion estado, org.springframework.data.domain.Pageable pageable);

    /** Historial completo: todas las operaciones del cliente (cualquier estado), mas recientes primero. */
    java.util.List<Transaccion> findByCuenta_Cliente_CorreoOrderByFechaCreacionDesc(
            String correo, org.springframework.data.domain.Pageable pageable);

    java.util.List<Transaccion> findByCuenta_Cliente_IdOrderByFechaCreacionDesc(
            Long clienteId, org.springframework.data.domain.Pageable pageable);

    /** Candidatas a conciliar con confirmTx. */
    List<Transaccion> findByEstadoAndFechaCreacionBetweenOrderByFechaCreacion(
            EstadoTransaccion estado, LocalDateTime desde, LocalDateTime hasta);

    /** Transacciones en un estado y creadas antes de una fecha (para forzar cierre de atoradas). */
    List<Transaccion> findByEstadoAndFechaCreacionBefore(EstadoTransaccion estado, LocalDateTime antesDe);
}
