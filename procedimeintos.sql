-- ============================================================
-- SISTEMA DE GESTIÓN INMOBILIARIA
-- Archivo: procedimientos.sql
-- Descripción: Procedimientos almacenados con manejo de errores,
--              transacciones y registro en logs_movimientos
--
-- Patrón usado en todos los procedimientos:
--   - START TRANSACTION para atomicidad
--   - PREPARE/EXECUTE/DEALLOCATE para prevenir inyección SQL
--   - ROW_COUNT() capturado ANTES de DEALLOCATE PREPARE
--   - EXIT HANDLER que hace ROLLBACK y escribe en error_logs
--   - Operaciones exitosas escriben en logs_movimientos
-- ============================================================

USE inmobiliaria;


-- ============================================================
-- PROCEDIMIENTO 1: registrar_pago
--
-- Registra un nuevo pago asociado a un contrato.
-- Valida que el contrato exista y esté activo antes de insertar.
--
-- Parámetros:
--   p_pago_id        → ID del pago (ej: 'PG004')
--   p_contrato_id    → ID del contrato al que pertenece
--   p_fecha_pago     → Fecha del pago
--   p_monto          → Valor del pago
--   p_tipo_pago_id   → ID del tipo de pago (ej: 'TP01')
--   p_estado_pago_id → ID del estado inicial (ej: 'EP02')
-- ============================================================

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


-- ============================================================
-- PROCEDIMIENTO 2: crear_contrato
--
-- Registra un nuevo contrato. Antes de insertar verifica que
-- el inmueble esté disponible (EI01).
-- El trigger trg_nuevo_contrato se encarga automáticamente de:
--   1. Escribir en logs_movimientos
--   2. Actualizar el estado del inmueble (Arrendado/Vendido)
--
-- Parámetros:
--   p_contrato_id      → ID del contrato (ej: 'CT004')
--   p_tipo_contrato_id → 'TC01' (Venta) o 'TC02' (Arriendo)
--   p_fecha_inicio     → Fecha de inicio
--   p_fecha_fin        → Fecha de fin (NULL para ventas)
--   p_valor_total      → Valor total pactado
--   p_cliente_id       → ID del cliente
--   p_inmueble_id      → ID del inmueble
--   p_agente_id        → ID del agente responsable
-- ============================================================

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


-- ============================================================
-- PROCEDIMIENTO 3: actualizar_estado_pago
--
-- Cambia el estado de un pago existente.
-- Uso típico: contador marca una cuota como pagada.
-- Registra el cambio en logs_movimientos.
--
-- Parámetros:
--   p_pago_id      → ID del pago a actualizar
--   p_nuevo_estado → Nuevo estado (ej: 'EP01' = Pagado)
-- ============================================================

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


-- ============================================================
-- PROCEDIMIENTO 4: actualizar_estado_inmueble
--
-- Cambia manualmente el estado de un inmueble.
-- El trigger trg_cambio_estado_inmueble registra el cambio
-- en logs_movimientos automáticamente.
--
-- Parámetros:
--   p_inmueble_id  → ID del inmueble
--   p_nuevo_estado → Nuevo estado (ej: 'EI01' = Disponible)
-- ============================================================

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


-- ============================================================
-- PROCEDIMIENTO 5: obtener_deuda_cliente
--
-- Consulta de negocio: muestra los contratos activos de un
-- cliente con su deuda pendiente calculada usando la función
-- deuda_contrato_arriendo().
-- Útil para gestión de cobro por parte del contador o agente.
--
-- Parámetros:
--   p_cliente_id → ID del cliente a consultar
-- ============================================================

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


-- ============================================================
-- PROCEDIMIENTO 6: finalizar_contrato
--
-- Marca un contrato como Finalizado (estado_contrato_id = 2)
-- y devuelve el inmueble al estado Disponible (EI01).
-- El trigger trg_cambio_estado_inmueble registra el cambio
-- del inmueble automáticamente en logs_movimientos.
--
-- Parámetros:
--   p_contrato_id → ID del contrato a finalizar
-- ============================================================

DELIMITER $$

CREATE PROCEDURE finalizar_contrato(
    IN p_contrato_id VARCHAR(10),
    IN p_nuevo_estado_id VARCHAR(10)  -- Ej: 'EC02' Finalizado, 'EC03' Cancelado
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_estado_actual VARCHAR(10);

    -- Verificar que el contrato exista
    SELECT COUNT(*), estado_contrato_id
    INTO v_existe, v_estado_actual
    FROM contratos
    WHERE contrato_id = p_contrato_id;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El contrato no existe';
    END IF;

    -- Verificar que esté activo
    IF v_estado_actual <> 'EC01' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Solo contratos activos pueden finalizarse o cancelarse';
    END IF;

    START TRANSACTION;

        -- Solo actualizamos el contrato
        UPDATE contratos
        SET estado_contrato_id = p_nuevo_estado_id
        WHERE contrato_id = p_contrato_id;

        -- Registrar movimiento funcional
        INSERT INTO logs_movimientos (
            nombre_del_movimiento,
            nombre_de_la_tabla,
            descripcion
        )
        VALUES (
            'FINALIZAR_CONTRATO',
            'contratos',
            CONCAT('Contrato ', p_contrato_id,
                ' cambiado a estado ', p_nuevo_estado_id)
        );

    COMMIT;

END$$

DELIMITER ;