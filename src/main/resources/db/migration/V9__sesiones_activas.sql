-- Exclusividad de sesion server-side: una sesion activa por usuario (correo).
CREATE TABLE sesiones_activas (
    id            BIGSERIAL PRIMARY KEY,
    correo        VARCHAR(150) NOT NULL UNIQUE,
    jti           VARCHAR(80)  NOT NULL,
    fecha_inicio  TIMESTAMP    NOT NULL
);
