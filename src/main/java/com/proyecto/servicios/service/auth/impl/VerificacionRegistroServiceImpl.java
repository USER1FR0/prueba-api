package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.CodigoRegistro;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.repositories.auth.CodigoRegistroRepository;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.service.auth.CorreoService;
import com.proyecto.servicios.service.auth.VerificacionRegistroService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDateTime;

/**
 * Verificacion de correo al registrar: envia un codigo de un solo uso (hasheado)
 * y activa la cuenta al validarlo. Controla expiracion y numero de intentos.
 */
@Service
@Slf4j
public class VerificacionRegistroServiceImpl implements VerificacionRegistroService {

    private static final SecureRandom RANDOM = new SecureRandom();

    private final CodigoRegistroRepository repository;
    private final UsuarioRepository usuarioRepository;
    private final CorreoService correoService;
    private final PasswordEncoder passwordEncoder;
    private final int longitud;
    private final int vigenciaMin;
    private final int maxIntentos;

    public VerificacionRegistroServiceImpl(CodigoRegistroRepository repository,
                                           UsuarioRepository usuarioRepository,
                                           CorreoService correoService,
                                           PasswordEncoder passwordEncoder,
                                           @Value("${otp.longitud:6}") int longitud,
                                           @Value("${otp.vigencia-min:15}") int vigenciaMin,
                                           @Value("${otp.max-intentos:5}") int maxIntentos) {
        this.repository = repository;
        this.usuarioRepository = usuarioRepository;
        this.correoService = correoService;
        this.passwordEncoder = passwordEncoder;
        this.longitud = longitud;
        this.vigenciaMin = vigenciaMin;
        this.maxIntentos = maxIntentos;
    }

    @Override
    @Transactional
    public void enviar(String correo) {
        String codigo = generarCodigo();
        CodigoRegistro cr = repository.findByCorreo(correo).orElseGet(CodigoRegistro::new);
        cr.setCorreo(correo);
        cr.setCodigoHash(passwordEncoder.encode(codigo));
        cr.setExpiraEn(LocalDateTime.now().plusMinutes(vigenciaMin));
        cr.setIntentos(0);
        cr.setVerificado(false);
        cr.setVerificadoEn(null);
        repository.save(cr);
        correoService.enviarCodigoRegistro(correo, codigo, vigenciaMin);
    }

    @Override
    @Transactional(noRollbackFor = CredencialesInvalidasException.class)
    public void verificar(String correo, String codigo) {
        CodigoRegistro cr = repository.findByCorreo(correo)
                .orElseThrow(() -> new CredencialesInvalidasException("Codigo invalido o expirado."));
        if (cr.expirado()) {
            throw new CredencialesInvalidasException("El codigo expiro. Solicita uno nuevo.");
        }
        if (cr.getIntentos() >= maxIntentos) {
            throw new CredencialesInvalidasException("Se agotaron los intentos. Solicita uno nuevo.");
        }
        if (!passwordEncoder.matches(codigo, cr.getCodigoHash())) {
            cr.setIntentos(cr.getIntentos() + 1);
            repository.save(cr);
            throw new CredencialesInvalidasException("Codigo incorrecto.");
        }
        // Pre-registro: el correo queda verificado; la cuenta aun NO existe y se creara al enviar el registro.
        cr.setVerificado(true);
        cr.setVerificadoEn(LocalDateTime.now());
        repository.save(cr);
        log.info("Correo verificado (pre-registro): {}", correo);
    }

    @Override
    @Transactional(readOnly = true)
    public boolean estaVerificado(String correo) {
        return repository.findByCorreo(correo)
                .map(cr -> cr.isVerificado()
                        && cr.getVerificadoEn() != null
                        && cr.getVerificadoEn().isAfter(LocalDateTime.now().minusMinutes(30)))
                .orElse(false);
    }

    @Override
    @Transactional
    public void consumir(String correo) {
        repository.deleteByCorreo(correo);
    }

    private String generarCodigo() {
        StringBuilder sb = new StringBuilder(longitud);
        for (int i = 0; i < longitud; i++) {
            sb.append(RANDOM.nextInt(10));
        }
        return sb.toString();
    }
}
