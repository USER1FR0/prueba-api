-- Verificacion de correo al registrar: un codigo activo por correo.
CREATE TABLE codigos_registro (
    id             BIGSERIAL PRIMARY KEY,
    correo         VARCHAR(150) NOT NULL UNIQUE,
    codigo_hash    VARCHAR(100) NOT NULL,
    expira_en      TIMESTAMP    NOT NULL,
    intentos       INTEGER      NOT NULL DEFAULT 0,
    fecha_creacion TIMESTAMP    NOT NULL
);
