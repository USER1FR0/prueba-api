package com.proyecto.servicios.service.auth;

public interface SesionService {

    /** Inicia sesion para el correo. Si ya hay una activa y forzar=false, lanza conflicto.
     *  Devuelve el jti (identificador de sesion) que debe viajar en el JWT. */
    String iniciar(String correo, boolean forzar);

    /** true si el jti corresponde a la sesion activa vigente del correo. */
    boolean esActiva(String correo, String jti);

    /** Cierra la sesion activa del correo (logout). */
    void cerrar(String correo);
}
