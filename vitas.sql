CREATE VIEW vista_inmuebles_disponibles AS
SELECT 
    inmueble_id,
    direccion,
    precio,
    estado_inmueble_id
FROM inmuebles
WHERE estado_inmueble_id = 'EI01';