-- 2FA obligatorio con TOTP (Google Authenticator) para todos los usuarios.
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_secret VARCHAR(64);
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS totp_enrolado BOOLEAN NOT NULL DEFAULT FALSE;
