package com.proyecto.servicios.security;

import com.proyecto.servicios.repositories.auth.UsuarioRepository;
import com.proyecto.servicios.service.auth.SesionService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

/**
 * Lee el header Authorization: Bearer <token>, valida el JWT y confirma que el usuario
 * siga ACTIVO y que el token corresponda a la SESION ACTIVA vigente (exclusividad server-side:
 * si el jti ya no es el activo, el token pertenece a una sesion finalizada). Coloca el rol
 * como authority (ROLE_*). Sin header, deja pasar sin autenticar (las rutas protegidas dan 401).
 */
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String HEADER = "Authorization";
    private static final String PREFIJO = "Bearer ";

    private final JwtProvider jwtProvider;
    private final JwtAuthenticationEntryPoint entryPoint;
    private final UsuarioRepository usuarioRepository;
    private final SesionService sesionService;

    public JwtAuthenticationFilter(JwtProvider jwtProvider,
                                   JwtAuthenticationEntryPoint entryPoint,
                                   UsuarioRepository usuarioRepository,
                                   SesionService sesionService) {
        this.jwtProvider = jwtProvider;
        this.entryPoint = entryPoint;
        this.usuarioRepository = usuarioRepository;
        this.sesionService = sesionService;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain chain) throws ServletException, IOException {
        String token = extraerToken(request);
        if (token != null) {
            try {
                JwtProvider.DatosToken datos = jwtProvider.validar(token);
                if (!usuarioRepository.existsByCorreoAndActivoTrue(datos.correo())) {
                    throw new TokenInvalidoException("Usuario inexistente o inactivo");
                }
                if (!sesionService.esActiva(datos.correo(), datos.jti())) {
                    throw new TokenInvalidoException("La sesion fue finalizada. Inicie sesion nuevamente.");
                }
                var authorities = List.of(new SimpleGrantedAuthority("ROLE_" + datos.rol()));
                var auth = new UsernamePasswordAuthenticationToken(datos.correo(), null, authorities);
                SecurityContextHolder.getContext().setAuthentication(auth);
            } catch (TokenInvalidoException ex) {
                SecurityContextHolder.clearContext();
                entryPoint.commence(request, response, new BadCredentialsException(ex.getMessage(), ex));
                return;
            }
        }
        chain.doFilter(request, response);
    }

    private String extraerToken(HttpServletRequest request) {
        String header = request.getHeader(HEADER);
        if (header == null || !header.startsWith(PREFIJO)) {
            return null;
        }
        String token = header.substring(PREFIJO.length()).trim();
        return token.isEmpty() ? null : token;
    }
}
