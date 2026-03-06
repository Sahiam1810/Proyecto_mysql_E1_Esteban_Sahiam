-- Consulta 1: Mostrar el precio promedio, máximo y mínimo de las propiedades agrupadas por ciudad (AVG, MAX, MIN, GROUP BY).

SELECT 
    ci.nombre_ciudad
    AVG(i.precio_venta, 0)
    MAX(i.precio_venta)
    MIN(i.precio_venta)
    ROUND(AVG(i.precio_arriendo,0))
    MAX(i.precio_arriendo)
    MIN(i.precio_arriendo)
FROM inmuebles i
JOIN ciudades ci ON ci.ciudad_id = i.ciudad_id
GROUP BY ci_ciudad_id, ci.nombre_ciudad
ORDER BY ci.nombre_ciudad;


-- Consulta 2: Listar las propiedades disponibles para arriendo cuyo precio 
-- esté entre 800000 y 2000000 (BETWEEN, WHERE, AND).


SELECT
    i.inmueble_id,
    i.titulo,
    i.precio_venta,
    e.estado_inmueble_id AS estado
FROM inmuebles i
JOIN estados_inmuebles e ON e.estado_inmueble_id = i.estado_inmueble_id
WHERE e.nombre_estado_inmueble = 'Arriendo'
    AND i.precio_venta BETWEEN 800000 AND 2000000
ORDER BY i.precio_venta ASC;


-- Consulta 3: Mostrar las propiedades que incluyen la palabra “Parque” 
-- en su dirección (LIKE '%Parque%').

SELECT
    i.inmueble_id,
    i.titulo,
    i.direccion,
FROM inmuebles i
WHERE i.direccion LIKE '%Parque%';


-- Consulta 4: Listar el nombre del agente inmobiliario, la cantidad de 
-- propiedades que administra y la ciudad principal donde las tiene 
-- (JOIN, GROUP BY, ORDER BY).

SELECT
    CONCAT(p.nombre, ' ', p.apellido)  AS vendedor,
    COUNT(c.contrato_id)
FROM agentes a
JOIN personas p  ON p.persona_id = a.persona_id
JOIN tipos_contratos tc ON tc.tipo_contrato_id = c.tipo_contrato_id
GROUP BY a.agente_id, p.nombre, p.apellido
ORDER BY total_vendidas DESC;

-- Consulta 5: Obtener las 5 propiedades más costosas y 
-- su respectivo cliente si ya fueron arrendadas (JOIN, ORDER BY DESC, LIMIT 5).

SELECT 
    i.inmueble_id,
    i.titulo,
    i.precio_venta,
    i.precio_arriendo,
    e.nombre_estado_inmueble AS estado,
    CONCAT(p.nombre, '', p.apellido) AS cliente
FROM inmuebles i
JOIN estados_inmuebles e ON e.estado_inmueble_id = i.estado_inmueble_id
LEFT JOIN contratos c ON c.inmueble_id = i.inmueble_id
LEFT JOIN clientes cl ON cl.cliente_id = c.cliente_id
LEFT JOIN personas p ON p.persona_id = cl.persona_id
ORDER BY I.inmueble_id;