-- Pre-verificacion de correo: el codigo se marca verificado ANTES de crear la cuenta.
ALTER TABLE codigos_registro ADD COLUMN IF NOT EXISTS verificado BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE codigos_registro ADD COLUMN IF NOT EXISTS verificado_en TIMESTAMP;
