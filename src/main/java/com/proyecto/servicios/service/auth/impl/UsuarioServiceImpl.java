package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.catalogo.Rol;
import com.proyecto.servicios.entity.auth.Usuario;
import com.proyecto.servicios.exception.ConflictoException;
import com.proyecto.servicios.exception.RecursoNoEncontradoException;
import com.proyecto.servicios.exception.ReglaNegocioException;
import com.proyecto.servicios.repositories.onboarding.ClienteRepository;
import com.proyecto.servicios.service.CuentaService;
import com.proyecto.servicios.model.auth.response.UsuarioResponse;
import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.service.auth.UsuarioService;
import com.proyecto.servicios.validation.PasswordValidator;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Slf4j
public class UsuarioServiceImpl implements UsuarioService {

    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final ClienteRepository clienteRepository;
    private final CuentaService cuentaService;

    public UsuarioServiceImpl(UsuarioRepository usuarioRepository, PasswordEncoder passwordEncoder,
                              ClienteRepository clienteRepository, CuentaService cuentaService) {
        this.usuarioRepository = usuarioRepository;
        this.passwordEncoder = passwordEncoder;
        this.clienteRepository = clienteRepository;
        this.cuentaService = cuentaService;
    }

    @Override
    @Transactional
    public Usuario crearParaCliente(Long clienteId, String correo, String rawPassword) {
        PasswordValidator.validar(rawPassword);
        if (usuarioRepository.existsByCorreo(correo)) {
            throw new ConflictoException("El correo " + correo + " ya esta en uso por otro usuario.");
        }
        Usuario usuario = new Usuario();
        usuario.setClienteId(clienteId);
        usuario.setCorreo(correo);
        usuario.setPasswordHash(passwordEncoder.encode(rawPassword));
        usuario.setActivo(true); // el correo ya se verifico antes del registro (pre-registro)
        // El PRIMER usuario registrado es el ejecutivo (ADMIN); los demas, clientes.
        boolean esPrimero = usuarioRepository.count() == 0;
        usuario.setRol(esPrimero ? Rol.ADMIN : Rol.CLIENTE);
        Usuario guardado = usuarioRepository.save(usuario);
        log.info("Usuario de acceso creado para cliente {}", clienteId);
        return guardado;
    }

    @Override
    @Transactional
    public void inactivarPorCliente(Long clienteId) {
        usuarioRepository.findByClienteId(clienteId).ifPresent(u -> {
            u.setActivo(false);
            usuarioRepository.save(u);
            log.info("Usuario del cliente {} inactivado por baja logica", clienteId);
        });
    }

    @Override
    @Transactional
    public void sincronizarCorreo(Long clienteId, String nuevoCorreo) {
        usuarioRepository.findByClienteId(clienteId).ifPresent(u -> {
            if (u.getCorreo().equalsIgnoreCase(nuevoCorreo)) {
                return;
            }
            if (usuarioRepository.existsByCorreo(nuevoCorreo)) {
                throw new ConflictoException("El correo " + nuevoCorreo + " ya esta en uso por otro usuario.");
            }
            u.setCorreo(nuevoCorreo);
            usuarioRepository.save(u);
        });
    }

    @Override
    @Transactional(readOnly = true)
    public List<UsuarioResponse> filtrarPorActivo(Boolean activo) {
        List<Usuario> usuarios = (activo == null)
                ? usuarioRepository.findAll()
                : usuarioRepository.findByActivo(activo);
        return usuarios.stream().map(this::toResponse).toList();
    }

    @Override
    @Transactional
    public UsuarioResponse cambiarEstatus(Long id, Boolean activo) {
        Usuario usuario = usuarioRepository.findById(id)
                .orElseThrow(() -> new RecursoNoEncontradoException("No se localizo ningun usuario con el id " + id + "."));
        // Un ejecutivo no se puede dar de baja a si mismo ni a otro admin (evita bloquear la administracion).
        if (Boolean.FALSE.equals(activo) && usuario.getRol() == Rol.ADMIN) {
            throw new ReglaNegocioException("No se puede inactivar a un ejecutivo (ADMIN).");
        }
        usuario.setActivo(activo);
        Usuario guardado = usuarioRepository.save(usuario);
        // Consistencia usuario<->cliente: el estatus se cascadea al cliente y sus cuentas.
        if (usuario.getClienteId() != null) {
            clienteRepository.findById(usuario.getClienteId()).ifPresent(c -> {
                c.setActivo(activo);
                clienteRepository.save(c);
            });
            if (Boolean.FALSE.equals(activo)) {
                cuentaService.inactivarCuentasDeCliente(usuario.getClienteId());
            }
        }
        return toResponse(guardado);
    }

    private UsuarioResponse toResponse(Usuario u) {
        return new UsuarioResponse(
                u.getId(), u.getClienteId(), u.getCorreo(), u.getActivo(),
                u.getFechaCreacion(), u.getFechaActualizacion());
    }

    @Override
    @org.springframework.transaction.annotation.Transactional(readOnly = true)
    public boolean esAdminPorCliente(Long clienteId) {
        return usuarioRepository.findByClienteId(clienteId)
                .map(u -> u.getRol() == com.proyecto.servicios.catalogo.Rol.ADMIN)
                .orElse(false);
    }
}
