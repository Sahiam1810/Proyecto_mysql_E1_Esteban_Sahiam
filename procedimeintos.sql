
USE inmobiliaria;

-- PROCEDIMIENTO 1: registrar_pago
--
-- Registra un nuevo pago asociado a un contrato.
-- Valida que el contrato exista y esté activo antes de insertar.

DELIMITER $$

CREATE PROCEDURE registrar_pago(
    IN p_pago_id VARCHAR(10),
    IN p_contrato_id VARCHAR(10),
    IN p_fecha_pago DATE,
    IN p_monto DECIMAL(15,2),
    IN p_tipo_pago_id VARCHAR(10),
    IN p_estado_pago_id VARCHAR(10)
)
BEGIN
    DECLARE v_codigo INT;
    DECLARE v_mensaje TEXT;
    DECLARE v_estado_contrato TINYINT;
    DECLARE v_filas INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_codigo = MYSQL_ERRNO,
            v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('registrar_pago', 'pagos', v_codigo, v_mensaje, 'Error técnico al registrar pago.');
        SELECT CONCAT('Error: ', v_mensaje) AS resultado;
    END;

    SELECT estado_contrato_id INTO v_estado_contrato
    FROM contratos WHERE contrato_id = p_contrato_id;

    IF v_estado_contrato IS NULL THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('registrar_pago', 'pagos', 0, 'Contrato no encontrado', CONCAT('El contrato ', p_contrato_id, ' no existe.'));
        SELECT CONCAT('Error: el contrato ', p_contrato_id, ' no existe.') AS resultado;

    ELSEIF v_estado_contrato <> 1 THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('registrar_pago', 'pagos', 0, 'Contrato no activo', CONCAT('El contrato ', p_contrato_id, ' no está activo.'));
        SELECT CONCAT('Error: el contrato ', p_contrato_id, ' no está activo.') AS resultado;

    ELSEIF p_monto <= 0 THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('registrar_pago', 'pagos', 0, 'Monto inválido', 'El monto debe ser mayor a cero.');
        SELECT 'Error: el monto del pago debe ser mayor a cero.' AS resultado;

    ELSE
        START TRANSACTION;

        SET @sql = 'INSERT INTO pagos (pago_id, contrato_id, fecha_pago, monto, tipo_pago_id, estado_pago_id)
                    VALUES (?, ?, ?, ?, ?, ?)';
        PREPARE stmt FROM @sql;
        SET @pid = p_pago_id; SET @cid = p_contrato_id; SET @fp = p_fecha_pago;
        SET @mon = p_monto;   SET @tp  = p_tipo_pago_id; SET @ep = p_estado_pago_id;
        EXECUTE stmt USING @pid, @cid, @fp, @mon, @tp, @ep;
        SET v_filas = ROW_COUNT();
        DEALLOCATE PREPARE stmt;

        INSERT INTO logs_movimientos (nombre_del_movimiento, nombre_de_la_tabla, descripcion)
        VALUES ('REGISTRO_PAGO', 'pagos',
                CONCAT('Pago ', p_pago_id, ' de $', p_monto, ' registrado para contrato ', p_contrato_id));

        COMMIT;
        SELECT CONCAT('Pago ', p_pago_id, ' registrado correctamente.') AS resultado;
    END IF;
END$$

DELIMITER ;

CALL registrar_pago('PG004', 'CT001', '2025-04-05', 1200000, 'TP02', 'EP02');
CALL registrar_pago('PG999', 'CT999', '2025-04-05', 1200000, 'TP02', 'EP02');
CALL registrar_pago('PG998', 'CT001', '2025-04-05', -500,    'TP02', 'EP02');

--

-- PROCEDIMIENTO 2: crear_contrato
--
-- Registra un nuevo contrato. Antes de insertar verifica que
-- el inmueble esté disponible (EI01).
-- El trigger trg_nuevo_contrato se encarga automáticamente de:
--   1. Escribir en logs_movimientos
--   2. Actualizar el estado del inmueble (Arrendado/Vendido)

DELIMITER $$

CREATE PROCEDURE crear_contrato(
    IN p_contrato_id VARCHAR(10),
    IN p_tipo_contrato_id VARCHAR(10),
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE,
    IN p_valor_total DECIMAL(15,2),
    IN p_cliente_id VARCHAR(10),
    IN p_inmueble_id VARCHAR(10),
    IN p_agente_id VARCHAR(10)
)
BEGIN
    DECLARE v_codigo          INT;
    DECLARE v_mensaje         TEXT;
    DECLARE v_estado_inmueble VARCHAR(10);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_codigo  = MYSQL_ERRNO,
            v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('crear_contrato', 'contratos', v_codigo, v_mensaje, 'Error técnico al crear contrato.');
        SELECT CONCAT('Error: ', v_mensaje) AS resultado;
    END;

    SELECT estado_inmueble_id INTO v_estado_inmueble
    FROM inmuebles WHERE inmueble_id = p_inmueble_id;

    IF v_estado_inmueble IS NULL THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('crear_contrato', 'contratos', 0, 'Inmueble no encontrado', CONCAT('El inmueble ', p_inmueble_id, ' no existe.'));
        SELECT CONCAT('Error: el inmueble ', p_inmueble_id, ' no existe.') AS resultado;

    ELSEIF v_estado_inmueble <> 'EI01' THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('crear_contrato', 'contratos', 0, 'Inmueble no disponible',
                CONCAT('El inmueble ', p_inmueble_id, ' no está disponible.'));
        SELECT CONCAT('Error: el inmueble ', p_inmueble_id, ' no está disponible.') AS resultado;

    ELSE
        START TRANSACTION;

        SET @sql = 'INSERT INTO contratos
                        (contrato_id, tipo_contrato_id, fecha_inicio, fecha_fin, valor_total, cliente_id, inmueble_id, agente_id)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)';
        PREPARE stmt FROM @sql;
        SET @cid = p_contrato_id;  SET @tip = p_tipo_contrato_id;
        SET @fi  = p_fecha_inicio; SET @ff  = p_fecha_fin;
        SET @val = p_valor_total;  SET @cli = p_cliente_id;
        SET @inm = p_inmueble_id;  SET @agt = p_agente_id;
        EXECUTE stmt USING @cid, @tip, @fi, @ff, @val, @cli, @inm, @agt;
        DEALLOCATE PREPARE stmt;

        -- El trigger trg_nuevo_contrato registra en logs_movimientos
        -- y actualiza el estado del inmueble automáticamente.

        COMMIT;
        SELECT CONCAT('Contrato ', p_contrato_id, ' creado. Estado del inmueble actualizado automáticamente.') AS resultado;
    END IF;
END$$

DELIMITER ;

CALL crear_contrato('CT004', 'TC02', '2025-05-01', '2026-04-30', 14400000, 'C003', 'I001', 'A001');
CALL crear_contrato('CT005', 'TC02', '2025-05-01', '2026-04-30', 14400000, 'C002', 'I001', 'A001');


-- PROCEDIMIENTO 3: actualizar_estado_pago
--
-- Cambia el estado de un pago existente.

DELIMITER $$

CREATE PROCEDURE actualizar_estado_pago(
    IN p_pago_id      VARCHAR(10),
    IN p_nuevo_estado VARCHAR(10)
)
BEGIN
    DECLARE v_codigo        INT;
    DECLARE v_mensaje       TEXT;
    DECLARE v_filas         INT;
    DECLARE v_estado_actual VARCHAR(10);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_codigo  = MYSQL_ERRNO,
            v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('actualizar_estado_pago', 'pagos', v_codigo, v_mensaje, 'Error técnico al actualizar pago.');
        SELECT CONCAT('Error: ', v_mensaje) AS resultado;
    END;

    SELECT estado_pago_id INTO v_estado_actual
    FROM pagos WHERE pago_id = p_pago_id;

    IF v_estado_actual IS NULL THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('actualizar_estado_pago', 'pagos', 0, 'Pago no encontrado', CONCAT('El pago ', p_pago_id, ' no existe.'));
        SELECT CONCAT('Error: el pago ', p_pago_id, ' no existe.') AS resultado;

    ELSE
        START TRANSACTION;

        SET @sql = 'UPDATE pagos SET estado_pago_id = ? WHERE pago_id = ?';
        PREPARE stmt FROM @sql;
        SET @est = p_nuevo_estado; SET @pid = p_pago_id;
        EXECUTE stmt USING @est, @pid;
        SET v_filas = ROW_COUNT();
        DEALLOCATE PREPARE stmt;

        INSERT INTO logs_movimientos (nombre_del_movimiento, nombre_de_la_tabla, descripcion)
        VALUES ('ACTUALIZACION_PAGO', 'pagos',
                CONCAT('Pago ', p_pago_id, ' cambio de ', v_estado_actual, ' a ', p_nuevo_estado));

        COMMIT;
        SELECT CONCAT('Pago ', p_pago_id, ' actualizado correctamente.') AS resultado;
    END IF;
END$$

DELIMITER ;

CALL actualizar_estado_pago('PG003', 'EP01');
CALL actualizar_estado_pago('PG999', 'EP01');


-- PROCEDIMIENTO 4: actualizar_estado_inmueble
--
-- Cambia manualmente el estado de un inmueble.
-- El trigger trg_cambio_estado_inmueble registra el cambio
-- en logs_movimientos automáticamente.


DELIMITER $$

CREATE PROCEDURE actualizar_estado_inmueble(
    IN p_inmueble_id  VARCHAR(10),
    IN p_nuevo_estado VARCHAR(10)
)
BEGIN
    DECLARE v_codigo  INT;
    DECLARE v_mensaje TEXT;
    DECLARE v_filas   INT;
    DECLARE v_existe  INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_codigo  = MYSQL_ERRNO,
            v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('actualizar_estado_inmueble', 'inmuebles', v_codigo, v_mensaje, 'Error técnico al actualizar inmueble.');
        SELECT CONCAT('Error: ', v_mensaje) AS resultado;
    END;

    SELECT COUNT(*) INTO v_existe FROM inmuebles WHERE inmueble_id = p_inmueble_id;

    IF v_existe = 0 THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('actualizar_estado_inmueble', 'inmuebles', 0, 'Inmueble no encontrado',
                CONCAT('El inmueble ', p_inmueble_id, ' no existe.'));
        SELECT CONCAT('Error: el inmueble ', p_inmueble_id, ' no existe.') AS resultado;

    ELSE
        START TRANSACTION;

        SET @sql = 'UPDATE inmuebles SET estado_inmueble_id = ? WHERE inmueble_id = ?';
        PREPARE stmt FROM @sql;
        SET @est = p_nuevo_estado; SET @iid = p_inmueble_id;
        EXECUTE stmt USING @est, @iid;
        SET v_filas = ROW_COUNT();
        DEALLOCATE PREPARE stmt;

        -- El trigger trg_cambio_estado_inmueble ya escribe en logs_movimientos.

        COMMIT;
        SELECT CONCAT('Estado del inmueble ', p_inmueble_id, ' actualizado a ', p_nuevo_estado, '.') AS resultado;
    END IF;
END$$

DELIMITER ;

CALL actualizar_estado_inmueble('I003', 'EI01');
CALL actualizar_estado_inmueble('I999', 'EI01');


-- PROCEDIMIENTO 5: obtener_deuda_cliente
--
-- Consulta de negocio: muestra los contratos activos de un
-- cliente con su deuda pendiente calculada usando la función
-- deuda_contrato_arriendo().


DELIMITER $$

CREATE PROCEDURE obtener_deuda_cliente(
    IN p_cliente_id VARCHAR(10)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;

    SELECT COUNT(*) INTO v_existe FROM clientes WHERE cliente_id = p_cliente_id;

    IF v_existe = 0 THEN
        INSERT INTO error_logs (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES ('obtener_deuda_cliente', 'contratos', 0, 'Cliente no encontrado',
                CONCAT('El cliente ', p_cliente_id, ' no existe.'));
        SELECT CONCAT('Error: el cliente ', p_cliente_id, ' no existe.') AS resultado;

    ELSE
        SELECT
            c.contrato_id,
            tc.nombre_tipo_contrato             AS tipo_contrato,
            i.titulo                            AS inmueble,
            c.valor_total,
            deuda_contrato_arriendo(c.contrato_id) AS deuda_pendiente,
            c.fecha_inicio,
            c.fecha_fin
        FROM contratos c
        INNER JOIN tipos_contratos tc ON tc.tipo_contrato_id = c.tipo_contrato_id
        INNER JOIN inmuebles i        ON i.inmueble_id       = c.inmueble_id
        WHERE c.cliente_id         = p_cliente_id
        AND c.estado_contrato_id = 1
        ORDER BY c.fecha_inicio;
    END IF;
END$$

DELIMITER ;

CALL obtener_deuda_cliente('C001');
CALL obtener_deuda_cliente('C999');


-- PROCEDIMIENTO 6: finalizar_contrato
--
-- Marca un contrato como Finalizado (estado_contrato_id = 2)
-- y devuelve el inmueble al estado Disponible (EI01).
-- El trigger trg_cambio_estado_inmueble registra el cambio
-- del inmueble automáticamente en logs_movimientos.


DELIMITER $$

CREATE PROCEDURE finalizar_contrato(
    IN p_contrato_id     VARCHAR(10),
    IN p_nuevo_estado_id TINYINT        -- 2 = Finalizado, 3 = Cancelado
)
BEGIN
    DECLARE v_estado_actual TINYINT;
    DECLARE v_filas        INT;
    DECLARE v_codigo       INT;
    DECLARE v_mensaje      TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_codigo  = MYSQL_ERRNO,
            v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO error_logs
            (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES
            ('finalizar_contrato', 'contratos', v_codigo, v_mensaje, 'Error técnico al finalizar contrato.');
        SELECT CONCAT('Error técnico: ', v_mensaje) AS resultado;
    END;

    -- Verificar que el contrato exista y obtener su estado
    SELECT estado_contrato_id
    INTO v_estado_actual
    FROM contratos
    WHERE contrato_id = p_contrato_id
    LIMIT 1;

	IF v_estado_actual IS NULL THEN
		INSERT INTO error_logs
			(nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
		VALUES
			('finalizar_contrato', 'contratos', 0, 'Contrato no encontrado',
			CONCAT('El contrato ', p_contrato_id, ' no existe.'));
		SELECT CONCAT('Error: el contrato ', p_contrato_id, ' no existe.') AS resultado;

	ELSEIF v_estado_actual <> 1 THEN
        INSERT INTO error_logs
            (nombre_del_procedimiento, nombre_de_la_tabla, codigo_de_error, error_message, mensaje_enviado)
        VALUES
            ('finalizar_contrato', 'contratos', 0, 'Contrato no activo',
            CONCAT('El contrato ', p_contrato_id, ' no está activo (estado actual: ', v_estado_actual, ').'));
        SELECT 'Error: solo contratos activos pueden finalizarse o cancelarse.' AS resultado;

    ELSE
        START TRANSACTION;

        SET @sql = 'UPDATE contratos SET estado_contrato_id = ? WHERE contrato_id = ?';
        PREPARE stmt FROM @sql;
        SET @est = p_nuevo_estado_id;
        SET @cid = p_contrato_id;
        EXECUTE stmt USING @est, @cid;
        SET v_filas = ROW_COUNT();
        DEALLOCATE PREPARE stmt;

        -- El trigger trg_inmueble_nuevamente_disponible se encarga
        -- de devolver el inmueble a Disponible si es arriendo.

        INSERT INTO logs_movimientos (nombre_del_movimiento, nombre_de_la_tabla, descripcion)
        VALUES (
            'FINALIZAR_CONTRATO',
            'contratos',
            CONCAT('Contrato ', p_contrato_id, ' cambiado a estado ', p_nuevo_estado_id)
        );

        COMMIT;
        SELECT CONCAT('Contrato ', p_contrato_id, ' finalizado correctamente.') AS resultado;
    END IF;

END$$

DELIMITER ;


-- Pruebas
CALL finalizar_contrato('CT001', 2);   -- Debe finalizar correctamente
CALL finalizar_contrato('CT999', 2);   -- Debe ir a error_logs: no existe
CALL finalizar_contrato('CT001', 2);   -- Debe ir a error_logs: ya no está activo