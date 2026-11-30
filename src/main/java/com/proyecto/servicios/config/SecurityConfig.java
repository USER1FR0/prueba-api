package com.proyecto.servicios.config;

import com.proyecto.servicios.security.JwtAuthenticationEntryPoint;
import com.proyecto.servicios.security.JwtAccessDeniedHandler;
import com.proyecto.servicios.security.JwtAuthenticationFilter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.Arrays;
import java.util.List;

/**
 * Stateless + JWT con autorizacion por roles.
 *  - Publico: login/verificar-otp, alta de cliente (registro), docs y health.
 *  - ADMIN: gestion de usuarios, clientes, cuentas, catalogo (sincronizar) y modulo personas.
 *  - CLIENTE (o cualquier autenticado): catalogo (consulta), saldo, transacciones e historial.
 * El rol viaja en el JWT y el filtro lo coloca como authority ROLE_*.
 */
@Configuration
public class SecurityConfig {

    private static final String[] RUTAS_PUBLICAS = {
            "/api/v1/auth/login",
            "/api/v1/auth/verificar-otp",
            "/api/v1/auth/verificar-registro",
            "/api/v1/auth/reenviar-registro",
            "/api/v1/codigos-postales/**",
            "/api-docs/**",
            "/swagger-ui/**",
            "/swagger-ui.html",
            "/actuator/health"
    };

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http,
                                                   JwtAuthenticationFilter jwtAuthenticationFilter,
                                                   JwtAuthenticationEntryPoint jwtAuthenticationEntryPoint,
                                                   JwtAccessDeniedHandler jwtAccessDeniedHandler)
            throws Exception {
        http
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .csrf(csrf -> csrf.disable())
                .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .exceptionHandling(eh -> eh
                        .authenticationEntryPoint(jwtAuthenticationEntryPoint)
                        .accessDeniedHandler(jwtAccessDeniedHandler))
                .authorizeHttpRequests(auth -> auth
                        // Publicas
                        .requestMatchers(RUTAS_PUBLICAS).permitAll()
                        .requestMatchers(HttpMethod.POST, "/api/v1/clientes").permitAll() // registro (signup)
                        .requestMatchers(HttpMethod.GET, "/productos/imagen/**").permitAll() // imagenes de servicios (sin auth para <img>)
                        .requestMatchers(HttpMethod.GET, "/api/v1/paises").permitAll() // catalogo de paises (registro publico)
                        .requestMatchers(HttpMethod.GET, "/api/v1/nacionalidades").permitAll() // catalogo de nacionalidades
                        .requestMatchers(HttpMethod.PATCH, "/api/v1/clientes/mi-perfil").authenticated() // autoedicion del cliente
                        .requestMatchers(HttpMethod.GET, "/api/v1/clientes/disponibilidad").permitAll() // validacion registro por paso
                        // Administrativas (ADMIN)
                        .requestMatchers("/api/v1/usuarios/**").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.POST, "/api/v1/clientes/buscar").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.PATCH, "/api/v1/clientes/**").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.POST, "/api/v1/cuentas").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.POST, "/api/v1/cuentas/asignar-saldo").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.POST, "/api/v1/cuentas/buscar").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.PATCH, "/api/v1/cuentas").hasRole("ADMIN")
                        .requestMatchers(HttpMethod.POST, "/productos/sincronizar").hasRole("ADMIN")
                        .requestMatchers("/personas", "/personasActualiza", "/personasElimina").hasRole("ADMIN")
                        // El resto requiere autenticacion (cualquier rol)
                        .anyRequest().authenticated())
                .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    /** Origenes permitidos (CORS). Por defecto cualquiera en dev; en prod limita via cors.allowed-origins. */
    @Value("${cors.allowed-origins:*}")
    private String origenesPermitidos;

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        if ("*".equals(origenesPermitidos.trim())) {
            config.setAllowedOriginPatterns(List.of("*"));
        } else {
            config.setAllowedOrigins(Arrays.stream(origenesPermitidos.split(",")).map(String::trim).toList());
        }
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        // Auth por Bearer (no cookies): no se requieren credenciales.
        config.setAllowCredentials(false);
        config.setMaxAge(3600L);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }
}
