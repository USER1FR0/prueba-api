package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.CodigoVerificacion;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;
import com.proyecto.servicios.repositories.auth.CodigoVerificacionRepository;
import com.proyecto.servicios.service.auth.CodigoVerificacionService;
import com.proyecto.servicios.service.auth.CodigoVerificacionService.Desafio;
import com.proyecto.servicios.service.auth.CorreoService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.UUID;

/**
 * Segundo factor (2FA) por OTP de correo. Genera un codigo de un solo uso, lo cifra,
 * lo envia y lo valida server-side. Controla expiracion, numero de intentos,
 * reutilizacion y limite de solicitudes (rate limit).
 */
@Service
@Slf4j
public class CodigoVerificacionServiceImpl implements CodigoVerificacionService {

    private static final SecureRandom RANDOM = new SecureRandom();

    private final CodigoVerificacionRepository repository;
    private final CorreoService correoService;
    private final PasswordEncoder passwordEncoder;
    private final int longitud;
    private final int vigenciaMin;
    private final int maxIntentos;
    private final int rateMax;
    private final int rateVentanaMin;

    public CodigoVerificacionServiceImpl(CodigoVerificacionRepository repository,
                                         CorreoService correoService,
                                         PasswordEncoder passwordEncoder,
                                         @Value("${otp.longitud:6}") int longitud,
                                         @Value("${otp.vigencia-min:5}") int vigenciaMin,
                                         @Value("${otp.max-intentos:5}") int maxIntentos,
                                         @Value("${otp.rate-limit.max:5}") int rateMax,
                                         @Value("${otp.rate-limit.ventana-min:15}") int rateVentanaMin) {
        this.repository = repository;
        this.correoService = correoService;
        this.passwordEncoder = passwordEncoder;
        this.longitud = longitud;
        this.vigenciaMin = vigenciaMin;
        this.maxIntentos = maxIntentos;
        this.rateMax = rateMax;
        this.rateVentanaMin = rateVentanaMin;
    }

    @Override
    @Transactional
    public PreAuthResponse generar(Usuario usuario) {
        long recientes = repository.countByUsuarioIdAndFechaCreacionAfter(
                usuario.getId(), LocalDateTime.now().minusMinutes(rateVentanaMin));
        if (recientes >= rateMax) {
            throw new ReglaNegocioException("Demasiadas solicitudes de codigo. Intente mas tarde.");
        }

        String codigo = generarCodigo();
        String preAuthToken = UUID.randomUUID().toString();
        LocalDateTime expira = LocalDateTime.now().plusMinutes(vigenciaMin);

        CodigoVerificacion cv = new CodigoVerificacion();
        cv.setUsuarioId(usuario.getId());
        cv.setPreAuthToken(preAuthToken);
        cv.setCodigoHash(passwordEncoder.encode(codigo));
        cv.setExpiraEn(expira);
        cv.setUsado(false);
        cv.setIntentos(0);
        repository.save(cv);

        correoService.enviarOtp(usuario.getCorreo(), codigo, vigenciaMin);

        return new PreAuthResponse(
                preAuthToken,
                expira.atZone(ZoneId.systemDefault()).toInstant(),
                "Se envio un codigo de verificacion a tu correo.",
                "CORREO", null, null);
    }

    @Override
    @Transactional(noRollbackFor = CredencialesInvalidasException.class)
    public Long validar(String preAuthToken, String codigo) {
        CodigoVerificacion cv = repository.findByPreAuthToken(preAuthToken)
                .orElseThrow(() -> new CredencialesInvalidasException("Codigo invalido o expirado."));

        if (cv.isUsado() || cv.expirado()) {
            throw new CredencialesInvalidasException("Codigo invalido o expirado.");
        }
        if (cv.getIntentos() >= maxIntentos) {
            throw new CredencialesInvalidasException("Se agotaron los intentos. Solicite un nuevo codigo.");
        }
        if (!passwordEncoder.matches(codigo, cv.getCodigoHash())) {
            cv.setIntentos(cv.getIntentos() + 1);
            repository.save(cv);
            throw new CredencialesInvalidasException("Codigo incorrecto.");
        }

        cv.setUsado(true);
        repository.save(cv);
        return cv.getUsuarioId();
    }


    @Override
    @Transactional
    public Desafio generarDesafio(Usuario usuario) {
        long recientes = repository.countByUsuarioIdAndFechaCreacionAfter(
                usuario.getId(), LocalDateTime.now().minusMinutes(rateVentanaMin));
        if (recientes >= rateMax) {
            throw new ReglaNegocioException("Demasiados intentos. Intente mas tarde.");
        }
        String preAuthToken = UUID.randomUUID().toString();
        LocalDateTime expira = LocalDateTime.now().plusMinutes(vigenciaMin);

        CodigoVerificacion cv = new CodigoVerificacion();
        cv.setUsuarioId(usuario.getId());
        cv.setPreAuthToken(preAuthToken);
        cv.setCodigoHash("TOTP"); // el factor es TOTP, no un codigo almacenado
        cv.setExpiraEn(expira);
        cv.setUsado(false);
        cv.setIntentos(0);
        repository.save(cv);

        return new Desafio(preAuthToken, expira.atZone(ZoneId.systemDefault()).toInstant());
    }

    @Override
    @Transactional
    public Long consumirDesafio(String preAuthToken) {
        CodigoVerificacion cv = repository.findByPreAuthToken(preAuthToken)
                .orElseThrow(() -> new CredencialesInvalidasException("Sesion de verificacion invalida o expirada."));
        if (cv.isUsado() || cv.expirado()) {
            throw new CredencialesInvalidasException("Sesion de verificacion invalida o expirada.");
        }
        cv.setUsado(true);
        repository.save(cv);
        return cv.getUsuarioId();
    }

    private String generarCodigo() {
        StringBuilder sb = new StringBuilder(longitud);
        for (int i = 0; i < longitud; i++) {
            sb.append(RANDOM.nextInt(10));
        }
        return sb.toString();
    }
}
