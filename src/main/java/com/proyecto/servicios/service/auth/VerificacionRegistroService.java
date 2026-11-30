package com.proyecto.servicios.service.auth;

public interface VerificacionRegistroService {
    /** Genera y envia el codigo de verificacion al correo. */
    void enviar(String correo);

    /** Valida el codigo y marca el correo como verificado (pre-registro). Lanza si es invalido/expirado. */
    void verificar(String correo, String codigo);

    /** true si el correo tiene una verificacion vigente (para permitir el registro). */
    boolean estaVerificado(String correo);

    /** Elimina la verificacion consumida tras completar el registro. */
    void consumir(String correo);
}
