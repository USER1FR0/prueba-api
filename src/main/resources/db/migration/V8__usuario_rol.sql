-- Roles de autorizacion. Los usuarios existentes quedan como CLIENTE.
ALTER TABLE usuarios ADD COLUMN rol VARCHAR(20) NOT NULL DEFAULT 'CLIENTE';
