-- 3. Funciones personalizadas (UDFs) para operaciones clave:
-- Calcular comisión de un agente en una venta. (por un contrato)
-- Calcular deuda pendiente en contratos de arriendo.
-- Obtener total de propiedades disponibles por tipo.

-- funcion1 Calcular comisión de un agente en una venta. (por un contrato)

DELIMITER $$

CREATE FUNCTION calcular_comision_venta(p_contrato_id VARCHAR(10))
RETURNS DECIMAL(15,2)
DETERMINISTIC
BEGIN
    DECLARE v_valor DECIMAL(15,2);
    DECLARE v_porcentaje DECIMAL(5,2);
    DECLARE v_comision DECIMAL(15,2);

    SELECT c.valor_total, a.comision_porcentaje
    INTO v_valor, v_porcentaje
    FROM contratos c
    INNER JOIN agentes a ON c.agente_id = a.agente_id
    INNER JOIN tipos_contratos tc ON c.tipo_contrato_id = tc.tipo_contrato_id
    WHERE c.contrato_id = p_contrato_id
    AND tc.nombre_tipo_contrato = 'Venta';

    SET v_comision = v_valor * v_porcentaje / 100;

    RETURN IFNULL(v_comision,0);
END$$

DELIMITER ;

SELECT calcular_comision_venta('CT002');


-- funcion 2 Calcular deuda pendiente en contratos de arriendo.


DELIMITER $$

CREATE FUNCTION deuda_contrato_arriendo(p_contrato_id VARCHAR(10))
RETURNS DECIMAL(15,2)
DETERMINISTIC
BEGIN
    DECLARE v_total DECIMAL(15,2);
    DECLARE v_pagado DECIMAL(15,2);
    DECLARE v_deuda DECIMAL(15,2);

    SELECT valor_total
    INTO v_total
    FROM contratos
    WHERE contrato_id = p_contrato_id;

    SELECT IFNULL(SUM(monto),0)
    INTO v_pagado
    FROM pagos
    WHERE contrato_id = p_contrato_id
    AND estado_pago_id = 'EP01';

    SET v_deuda = v_total - v_pagado;

    RETURN IFNULL(v_deuda,0);
END$$

DELIMITER ;

SELECT calcular_comision_venta('CT002');

-- FUNCION 3 -- Obtener total de propiedades disponibles por tipo.

DELIMITER $$

CREATE FUNCTION total_inmuebles_disponibles(p_tipo VARCHAR(40))
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_total INT;

    SELECT COUNT(*)
    INTO v_total
    FROM inmuebles i
    JOIN tipos_inmuebles t ON i.tipo_inmueble_id = t.tipo_inmueble_id
    JOIN estados_inmuebles e ON i.estado_inmueble_id = e.estado_inmueble_id
    WHERE t.nombre_tipo_inmueble = p_tipo
    AND e.nombre_estado_inmueble = 'Disponible';

    RETURN IFNULL(v_total,0);
END$$

DELIMITER ;

SELECT total_inmuebles_disponibles('Casa');