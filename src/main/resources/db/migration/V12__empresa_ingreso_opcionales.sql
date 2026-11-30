-- Empresa e ingreso mensual pasan a ser opcionales (coherente con el backend).
ALTER TABLE clientes ALTER COLUMN empresa DROP NOT NULL;
ALTER TABLE clientes ALTER COLUMN ingreso_mensual DROP NOT NULL;
