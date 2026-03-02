-- Activar
SET GLOBAL event_scheduler = ON;

SHOW VARIABLES LIKE 'event_scheduler';


-- Evento reporte de pagos pendientes mensual
DELIMITER $$

CREATE EVENT ev_reporte_pagos_pendientes
ON SCHEDULE EVERY 1 MONTH
STARTS '2026-03-01 00:00:00'
DO
BEGIN

    INSERT INTO reporte_pagos_pendientes (
        fecha_reporte,
        contrato_id,
        cliente_id,
        propiedad_id,
        tipo_contrato,
        monto_pendiente,
        cantidad_pagos
    )
    SELECT
        CURDATE(),
        c.contrato_id,
        c.cliente_id,
        c.inmueble_id,
        tc.nombre_tipo_contrato,
        fn_deuda_contrato_arriendo(c.contrato_id),
        COUNT(p.pago_id)
    FROM contratos c
    JOIN tipos_contratos tc ON c.tipo_contrato_id = tc.tipo_contrato_id
    LEFT JOIN pagos p 
        ON p.contrato_id = c.contrato_id
        AND p.estado_pago_id = 'EP02'
    WHERE tc.nombre_tipo_contrato = 'Arriendo'
    AND c.estado_contrato_id = 1
    AND fn_deuda_contrato_arriendo(c.contrato_id) > 0
    GROUP BY
        c.contrato_id,
        c.cliente_id,
        c.inmueble_id,
        tc.nombre_tipo_contrato;

END$$

DELIMITER ;



-- Evento generar factura mensual
DELIMITER $$

CREATE EVENT generar_facturacion_mensual
ON SCHEDULE EVERY 1 MONTH
STARTS '2026-03-01 00:10:00'
DO
BEGIN

    INSERT INTO facturas (
        contrato_id,
        fecha_emision,
        fecha_vencimiento,
        monto,
        estado_factura_id
    )
    SELECT
        c.contrato_id,
        CURDATE(),
        DATE_ADD(CURDATE(), INTERVAL 15 DAY),
        c.valor_total,
        1
    FROM contratos c
    JOIN tipos_contratos tc 
        ON c.tipo_contrato_id = tc.tipo_contrato_id
    WHERE tc.nombre_tipo_contrato = 'Arriendo'
    AND c.estado_contrato_id = 1
    AND NOT EXISTS (
        SELECT 1
        FROM facturas f
        WHERE f.contrato_id = c.contrato_id
        AND MONTH(f.fecha_emision) = MONTH(CURDATE())
        AND YEAR(f.fecha_emision) = YEAR(CURDATE())
    );

END$$

DELIMITER ;