USE inmobiliaria;

-- Vista de inmuebles disponibles

CREATE OR REPLACE VIEW v_inmuebles_disponibles AS
SELECT
    i.inmueble_id,
    i.titulo,
    t.nombre_tipo_inmueble AS tipo,
    i.direccion,
    c.nombre_ciudad AS ciudad,
    i.area_m2,
    i.habitaciones,
    i.banos,
    i.precio_venta,
    i.precio_arriendo,
    CONCAT(p.nombre, ' ', p.apellido) AS agente,
    i.fecha_registro
FROM inmuebles i
JOIN tipos_inmuebles t ON t.tipo_inmueble_id = i.tipo_inmueble_id
JOIN estados_inmuebles e ON e.estado_inmueble_id = i.estado_inmueble_id
JOIN ciudades c ON c.ciudad_id = i.ciudad_id
JOIN agentes a ON a.agente_id = i.agente_id
JOIN personas p ON p.persona_id = a.persona_id
WHERE e.nombre_estado_inmueble = 'Disponible';

SELECT * FROM v_inmuebles_disponibles;


-- Vista contratos activos

CREATE OR REPLACE VIEW v_contratos_activos AS
SELECT
    ct.contrato_id,
    tc.nombre_tipo_contrato AS tipo_contrato,
    CONCAT(pc.nombre, ' ', pc.apellido) AS cliente,
    i.titulo AS inmueble,
    ci.nombre_ciudad AS ciudad,
    ct.valor_total,
    ct.fecha_inicio,
    ct.fecha_fin,
    CONCAT(pa.nombre, ' ', pa.apellido) AS agente
FROM contratos ct
JOIN tipos_contratos tc ON tc.tipo_contrato_id = ct.tipo_contrato_id
JOIN estados_contratos ec ON ec.estado_contrato_id = ct.estado_contrato_id
JOIN clientes cl ON cl.cliente_id = ct.cliente_id
JOIN personas pc ON pc.persona_id = cl.persona_id
JOIN inmuebles i  ON i.inmueble_id = ct.inmueble_id
JOIN ciudades ci ON ci.ciudad_id = i.ciudad_id
JOIN agentes ag ON ag.agente_id = ct.agente_id
JOIN personas pa ON pa.persona_id = ag.persona_id
WHERE ec.nombre_estado = 'Activo';

SELECT * FROM v_contratos_activos;


-- Vista de pagos pendientes
CREATE OR REPLACE VIEW v_pagos_pendientes_y_vencidos AS
SELECT
    p.pago_id,
    ct.contrato_id,
    CONCAT(pc.nombre, ' ', pc.apellido) AS cliente,
    i.titulo AS inmueble,
    p.fecha_pago,
    p.monto,
    tp.nombre_tipo_pago AS tipo_pago,
    ep.nombre_estado_pago AS estado_pago
FROM pagos p
JOIN estados_pagos ep ON ep.estado_pago_id = p.estado_pago_id
JOIN tipos_pagos tp ON tp.tipo_pago_id = p.tipo_pago_id
JOIN contratos ct ON ct.contrato_id = p.contrato_id
JOIN clientes cl ON cl.cliente_id = ct.cliente_id
JOIN personas pc ON pc.persona_id = cl.persona_id
JOIN inmuebles i ON i.inmueble_id = ct.inmueble_id
WHERE ep.nombre_estado_pago IN ('Pendiente', 'Vencido')
ORDER BY p.fecha_pago ASC;

SELECT * FROM v_pagos_pendientes_y_vencidos;



SHOW FULL TABLES WHERE Table_type = 'VIEW';