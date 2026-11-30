package com.proyecto.servicios.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;

/**
 * Genera y valida tokens JWT firmados con HS256. El token lleva el rol (autorizacion)
 * y un jti que identifica la sesion (exclusividad server-side). El secreto proviene de
 * una variable de entorno (security.jwt.secret).
 */
@Component
public class JwtProvider {

    private final SecretKey key;
    private final long expirationMs;
    private final String issuer;

    public JwtProvider(@Value("${security.jwt.secret}") String secret,
                       @Value("${security.jwt.expiration-ms:3600000}") long expirationMs,
                       @Value("${security.jwt.issuer:onboarding-api}") String issuer) {
        if (secret == null || secret.getBytes(StandardCharsets.UTF_8).length < 32) {
            throw new IllegalStateException(
                    "security.jwt.secret debe tener al menos 32 caracteres (configura JWT_SECRET en el .env)");
        }
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.expirationMs = expirationMs;
        this.issuer = issuer;
    }

    /** Resultado de la generacion: token + instantes de emision y expiracion. */
    public record TokenGenerado(String token, Instant emitidoEn, Instant expiraEn, long expiraEnMs) {}

    /** Datos extraidos de un token valido. */
    public record DatosToken(String correo, String rol, String jti) {}

    public TokenGenerado generar(String correo, String rol, String jti) {
        Instant ahora = Instant.now();
        Instant exp = ahora.plusMillis(expirationMs);
        String token = Jwts.builder()
                .issuer(issuer)
                .subject(correo)
                .id(jti)
                .claim("rol", rol)
                .issuedAt(Date.from(ahora))
                .expiration(Date.from(exp))
                .signWith(key)
                .compact();
        return new TokenGenerado(token, ahora, exp, expirationMs);
    }

    /**
     * Valida la firma y la expiracion y devuelve correo, rol y jti.
     * Lanza TokenInvalidoException si el token no es valido o esta vencido.
     */
    public DatosToken validar(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(key)
                    .requireIssuer(issuer)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
            return new DatosToken(claims.getSubject(), claims.get("rol", String.class), claims.getId());
        } catch (JwtException | IllegalArgumentException e) {
            throw new TokenInvalidoException("Token invalido o expirado");
        }
    }
}
