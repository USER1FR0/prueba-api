-- 2FA: codigos OTP de un solo uso para el segundo factor por correo.
CREATE TABLE codigos_verificacion (
    id              BIGSERIAL PRIMARY KEY,
    usuario_id      BIGINT       NOT NULL REFERENCES usuarios(id),
    pre_auth_token  VARCHAR(80)  NOT NULL UNIQUE,
    codigo_hash     VARCHAR(100) NOT NULL,
    expira_en       TIMESTAMP    NOT NULL,
    usado           BOOLEAN      NOT NULL DEFAULT FALSE,
    intentos        INTEGER      NOT NULL DEFAULT 0,
    fecha_creacion  TIMESTAMP    NOT NULL
);
CREATE INDEX idx_codver_usuario_fecha ON codigos_verificacion (usuario_id, fecha_creacion);
CREATE INDEX idx_codver_preauth       ON codigos_verificacion (pre_auth_token);
