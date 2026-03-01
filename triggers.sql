DELIMITER $$

CREATE TRIGGER trg_cambio_estado_inmueble
AFTER UPDATE ON inmuebles
FOR EACH ROW
BEGIN
    DECLARE v_estado_anterior VARCHAR(40);
    DECLARE v_estado_nuevo    VARCHAR(40);

    IF OLD.estado_inmueble_id <> NEW.estado_inmueble_id THEN

        SELECT nombre_estado_inmueble INTO v_estado_anterior
        FROM estados_inmuebles WHERE estado_inmueble_id = OLD.estado_inmueble_id;

        SELECT nombre_estado_inmueble INTO v_estado_nuevo
        FROM estados_inmuebles WHERE estado_inmueble_id = NEW.estado_inmueble_id;

        INSERT INTO logs_movimientos (nombre_del_movimiento, nombre_de_la_tabla, descripcion)
        VALUES (
            'CAMBIO_ESTADO_INMUEBLE',
            'inmuebles',
            CONCAT('Inmueble ', NEW.inmueble_id,
                ' cambio de "', v_estado_anterior,
                '" a "', v_estado_nuevo, '"')
        );

    END IF;
END$$

DELIMITER ;




DELIMITER $$

CREATE TRIGGER trg_nuevo_contrato
AFTER INSERT ON contratos
FOR EACH ROW
BEGIN
    DECLARE v_tipo VARCHAR(100);

    -- Registrar en logs
    INSERT INTO logs_movimientos (nombre_del_movimiento, nombre_de_la_tabla, descripcion)
    VALUES (
        'NUEVO_CONTRATO', 'contratos',
        CONCAT('Contrato ', NEW.contrato_id, ' creado para inmueble ',
            NEW.inmueble_id, ' cliente ', NEW.cliente_id)
    );

    -- Actualizar estado del inmueble según tipo de contrato
    SELECT nombre_tipo_contrato INTO v_tipo
    FROM tipos_contratos WHERE tipo_contrato_id = NEW.tipo_contrato_id;

    IF v_tipo = 'EI02' THEN -- arrendado
        UPDATE inmuebles SET estado_inmueble_id = 'EI02' WHERE inmueble_id = NEW.inmueble_id;
    ELSEIF v_tipo = 'EI03' THEN -- venta
        UPDATE inmuebles SET estado_inmueble_id = 'EI03' WHERE inmueble_id = NEW.inmueble_id;
    END IF;
END$$

DELIMITER ;



-- Trigger AFTER UPDATE en contratos para devolver inmueble a Disponible si se cancela.
DELIMITER $$

CREATE TRIGGER trg_inmueble_nuevamente_disponible
AFTER UPDATE ON contratos
FOR EACH ROW
BEGIN
    DECLARE v_tipo VARCHAR(10);

    -- Verificar que el estado realmente cambió
    IF OLD.estado_contrato_id <> NEW.estado_contrato_id THEN

        -- Solo si estaba ACTIVO y pasa a Finalizado o Cancelado
        IF OLD.estado_contrato_id = 1
        AND (NEW.estado_contrato_id = 2
            OR NEW.estado_contrato_id = 3) THEN

        -- Obtener tipo de contrato
            SELECT nombre_tipo_contrato 
            INTO v_tipo
            FROM tipos_contratos
            WHERE tipo_contrato_id = NEW.tipo_contrato_id;

            -- Si es ARRIENDO y pasa a Finalizado (2) o Cancelado (3)
            IF v_tipo = 'Arriendo' THEN

                UPDATE inmuebles
                SET estado_inmueble_id = 'EI01' -- Disponible
                WHERE inmueble_id = NEW.inmueble_id;

            -- Registrar movimiento
                INSERT INTO logs_movimientos (
                    nombre_del_movimiento,
                    nombre_de_la_tabla,
                    descripcion
                )
                VALUES (
                    'INMUEBLE_DISPONIBLE',
                    'inmuebles',
                    CONCAT('Inmueble ', NEW.inmueble_id,
                        ' vuelve a Disponible por finalización/cancelación del contrato ',
                        NEW.contrato_id)
                );

            END IF;

        END IF;

    END IF;

END$$

DELIMITER ;


-- si el contrato esta como finalizado o cancelado no puede  retornar a activo

DELIMITER $$

CREATE TRIGGER trg_no_reactivar_contrato
BEFORE UPDATE ON contratos
FOR EACH ROW
BEGIN

    -- Si el contrato estaba Finalizado (2) o Cancelado (3)
    -- y lo intentan volver a Activo (1)
    IF (OLD.estado_contrato_id IN (2,3)) 
    AND NEW.estado_contrato_id = 1 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No se puede reactivar un contrato finalizado o cancelado. Debe crearse un nuevo contrato.';

    END IF;

END$$

DELIMITER ;


DELIMITER $$

CREATE TRIGGER trg_no_reactivar_contrato
BEFORE INSERT ON contratos
FOR EACH ROW
BEGIN

    -- Si el contrato estaba Finalizado (2) o Cancelado (3)
    -- y lo intentan volver a Activo (1)
    IF (OLD.estado_contrato_id IN (2,3)) 
    AND NEW.estado_contrato_id = 1 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No se puede reactivar un contrato finalizado o cancelado. Debe crearse un nuevo contrato.';

    END IF;

END$$

DELIMITER ; -- crear procedimiento para enviar el "error - intento de reactivar contrato" en logs_movimientos

-- Verificar que existe precio de venta o precio de arriendo para poder insertar o actualizar un inmueble

DELIMITER $$

CREATE TRIGGER trg_validar_precio_inmueble_insert
BEFORE INSERT ON inmuebles
FOR EACH ROW
BEGIN
    IF NEW.precio_venta IS NULL AND NEW.precio_arriendo IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El inmueble debe tener al menos precio de venta o precio de arriendo.';
    END IF;
END$$

DELIMITER ;


DELIMITER $$

CREATE TRIGGER trg_validar_precio_inmueble_update
BEFORE UPDATE ON inmuebles
FOR EACH ROW
BEGIN
    IF NEW.precio_venta IS NULL AND NEW.precio_arriendo IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El inmueble debe tener al menos precio de venta o precio de arriendo.';
    END IF;
END$$

DELIMITER ;