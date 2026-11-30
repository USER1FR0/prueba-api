-- Guardar que producto/servicio se compro en cada transaccion (para el comprobante/historial).
ALTER TABLE transacciones ADD COLUMN IF NOT EXISTS producto_nombre VARCHAR(150);
ALTER TABLE transacciones ADD COLUMN IF NOT EXISTS servicio_nombre VARCHAR(150);
