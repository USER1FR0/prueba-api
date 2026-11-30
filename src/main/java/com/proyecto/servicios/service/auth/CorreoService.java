package com.proyecto.servicios.service.auth;

public interface CorreoService {
    /** Codigo OTP del segundo factor (login). */
    void enviarOtp(String destino, String codigo, int vigenciaMin);

    /** Codigo de verificacion de correo (activacion al registrar). */
    void enviarCodigoRegistro(String destino, String codigo, int vigenciaMin);

    /** Comprobante de una operacion (pago/recarga). */
    void enviarComprobante(String destino, String producto, String servicio, String referencia,
                           String monto, String estado, String autorizacion, String cuenta,
                           String saldo, String fecha, String leyenda, Integer idServicio);

    /** Aviso de abono de saldo a la cuenta del cliente. */
    void enviarAbono(String destino, String numeroCuenta, String monto, String saldoNuevo);
}
