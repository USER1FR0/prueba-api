package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.CredencialesInvalidasException;
import com.proyecto.servicios.model.auth.request.LoginRequest;
import com.proyecto.servicios.model.auth.request.VerificarOtpRequest;
import com.proyecto.servicios.model.auth.response.LoginResponse;
import com.proyecto.servicios.model.auth.response.PreAuthResponse;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.security.JwtProvider;
import com.proyecto.servicios.service.auth.AuthService;
import com.proyecto.servicios.service.auth.CodigoVerificacionService;
import com.proyecto.servicios.service.auth.CodigoVerificacionService.Desafio;
import com.proyecto.servicios.service.auth.SesionService;
import com.proyecto.servicios.service.auth.TotpService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Autenticacion en DOS pasos con 2FA OBLIGATORIO por TOTP (Google Authenticator):
 *   1) login: valida correo+password. Si el usuario no esta enrolado, genera su secreto
 *      y devuelve el QR (modo ENROLAR); si ya lo esta, pide el codigo (modo TOTP).
 *   2) verificarOtp: valida el codigo TOTP, (enrola si era la primera vez), abre sesion y emite JWT.
 */
@Service
@Slf4j
public class AuthServiceImpl implements AuthService {

    private static final String CREDENCIALES_INVALIDAS = "Correo o password incorrectos";
    private static final String TIPO_TOKEN = "Bearer";

    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtProvider jwtProvider;
    private final CodigoVerificacionService codigoVerificacionService;
    private final SesionService sesionService;
    private final TotpService totpService;

    public AuthServiceImpl(UsuarioRepository usuarioRepository,
                           PasswordEncoder passwordEncoder,
                           JwtProvider jwtProvider,
                           CodigoVerificacionService codigoVerificacionService,
                           SesionService sesionService,
                           TotpService totpService) {
        this.usuarioRepository = usuarioRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtProvider = jwtProvider;
        this.codigoVerificacionService = codigoVerificacionService;
        this.sesionService = sesionService;
        this.totpService = totpService;
    }

    @Override
    @Transactional
    public PreAuthResponse login(LoginRequest request) {
        Usuario usuario = usuarioRepository.findByCorreo(request.getCorreo())
                .orElseThrow(() -> new CredencialesInvalidasException(CREDENCIALES_INVALIDAS));

        if (Boolean.FALSE.equals(usuario.getActivo())
                || !passwordEncoder.matches(request.getPassword(), usuario.getPasswordHash())) {
            throw new CredencialesInvalidasException(CREDENCIALES_INVALIDAS);
        }

        Desafio d = codigoVerificacionService.generarDesafio(usuario);

        if (!Boolean.TRUE.equals(usuario.getTotpEnrolado())) {
            String secreto = usuario.getTotpSecret();
            if (secreto == null || secreto.isBlank()) {
                secreto = totpService.generarSecreto();
                usuario.setTotpSecret(secreto);
                usuarioRepository.save(usuario);
            }
            log.info("Login de {}: pendiente de enrolar TOTP", usuario.getCorreo());
            return new PreAuthResponse(
                    d.preAuthToken(), d.expiraEn(),
                    "Escanea el QR en Google Authenticator y escribe el codigo que genera.",
                    "ENROLAR",
                    totpService.otpauthUri(usuario.getCorreo(), secreto),
                    totpService.qrDataUri(usuario.getCorreo(), secreto));
        }

        log.info("Login de {}: pedir codigo TOTP", usuario.getCorreo());
        return new PreAuthResponse(
                d.preAuthToken(), d.expiraEn(),
                "Escribe el codigo de Google Authenticator.", "TOTP", null, null);
    }

    @Override
    @Transactional
    public LoginResponse verificarOtp(VerificarOtpRequest request) {
        Long usuarioId = codigoVerificacionService.consumirDesafio(request.getPreAuthToken());
        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new CredencialesInvalidasException(CREDENCIALES_INVALIDAS));

        if (request.isConfirmadoBiometrico()) {
            // Biometria como 2do factor (movil). Solo si YA esta enrolado: el enrolamiento
            // exige el codigo TOTP para probar que la cuenta configuro el Authenticator.
            if (!Boolean.TRUE.equals(usuario.getTotpEnrolado())) {
                throw new CredencialesInvalidasException("Configura Google Authenticator la primera vez.");
            }
        } else {
            if (request.getCodigo() == null || request.getCodigo().isBlank()
                    || !totpService.validar(usuario.getTotpSecret(), request.getCodigo())) {
                throw new CredencialesInvalidasException("Codigo invalido. Revisa Google Authenticator.");
            }
            if (!Boolean.TRUE.equals(usuario.getTotpEnrolado())) {
                usuario.setTotpEnrolado(true);
                usuarioRepository.save(usuario);
                log.info("Usuario {} enrolado en TOTP", usuario.getCorreo());
            }
        }

        // Exclusividad de sesion: si ya hay una activa y no se fuerza, SesionService lanza conflicto (409).
        String jti = sesionService.iniciar(usuario.getCorreo(), request.isForzarSesion());

        JwtProvider.TokenGenerado t = jwtProvider.generar(
                usuario.getCorreo(), usuario.getRol().name(), jti);
        log.info("Login 2FA (TOTP) completo para {} (rol {})", usuario.getCorreo(), usuario.getRol());

        return new LoginResponse(
                usuario.getCorreo(), TIPO_TOKEN, t.token(),
                t.emitidoEn(), t.expiraEn(), t.expiraEnMs() / 1000);
    }

    @Override
    public void logout(String correo) {
        sesionService.cerrar(correo);
    }
}
