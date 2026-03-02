-- 3. Funciones personalizadas (UDFs) para operaciones clave:
-- Calcular comisión de un agente en una venta. (por un contrato)
-- Calcular deuda pendiente en contratos de arriendo.
-- Obtener total de propiedades disponibles por tipo.

-- funcion1 Calcular comisión de un agente en una venta. (por un contrato)

DELIMITER $$

CREATE FUNCTION calcular_comision_venta(p_contrato_id VARCHAR(10))
RETURNS DECIMAL(15,2)
DETERMINISTIC
READS SQL DATA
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

    IF v_valor IS NULL OR v_porcentaje IS NULL THEN
        RETURN 0;
    END IF;


    SET v_comision = v_valor * v_porcentaje / 100;

    RETURN v_comision;
END$$

DELIMITER ;

SELECT calcular_comision_venta('CT002');
-- Resultado esperado: 7500000.00 (250,000,000 × 3%)


-- funcion 2 Calcular deuda pendiente en contratos de arriendo.


DELIMITER $$

CREATE FUNCTION deuda_contrato_arriendo(p_contrato_id VARCHAR(10))
RETURNS DECIMAL(15,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total   DECIMAL(15,2) DEFAULT 0;
    DECLARE v_pagado  DECIMAL(15,2) DEFAULT 0;
    DECLARE v_es_arriendo INT DEFAULT 0;

    SELECT COUNT(*) INTO v_es_arriendo
    FROM contratos c
    JOIN tipos_contratos tc ON c.tipo_contrato_id = tc.tipo_contrato_id
    WHERE c.contrato_id = p_contrato_id
    AND tc.nombre_tipo_contrato = 'Arriendo';

    -- Si el contrato no es de arriendo o no existe, retorna 0
    IF v_es_arriendo = 0 THEN
        RETURN 0;
    END IF;

    SELECT valor_total INTO v_total
    FROM contratos
    WHERE contrato_id = p_contrato_id;

    SELECT IFNULL(SUM(monto),0)
    INTO v_pagado
    FROM pagos
    WHERE contrato_id = p_contrato_id
    AND estado_pago_id = 'EP01';

    RETURN IFNULL(v_total - v_pagado, 0);
END$$

DELIMITER ;

SELECT deuda_contrato_arriendo('CT001');
-- Resultado esperado: 13200000.00


-- FUNCION 3 -- Obtener total de propiedades disponibles por tipo.

DELIMITER $$

CREATE FUNCTION total_inmuebles_disponibles(p_tipo VARCHAR(40))
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total INT;

    SELECT COUNT(*)
    INTO v_total
    FROM inmuebles i
    JOIN tipos_inmuebles t ON i.tipo_inmueble_id = t.tipo_inmueble_id
    JOIN estados_inmuebles e ON i.estado_inmueble_id = e.estado_inmueble_id
    WHERE t.nombre_tipo_inmueble = p_tipo
    AND i.estado_inmueble_id = 'EI01';

    RETURN IFNULL(v_total,0);
END$$

DELIMITER ;

SELECT total_inmuebles_disponibles('Casa');
-- Resultado esperado: 1