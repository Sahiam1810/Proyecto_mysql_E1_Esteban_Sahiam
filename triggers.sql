DELIMITER $$

CREATE TRIGGER trg_cambio_estado_inmueble
AFTER UPDATE ON inmuebles
FOR EACH ROW
BEGIN
    IF OLD.estado_inmueble_id <> NEW.estado_inmueble_id THEN
        INSERT INTO logs_movimientos (
            nombre_del_movimiento,
            nombre_de_la_tabla,
            descripcion
        )
        VALUES (
            'CAMBIO_ESTADO_INMUEBLE',
            'inmuebles',
            CONCAT(
                'Inmueble ', NEW.inmueble_id,
                ' cambio de estado ',
                OLD.estado_inmueble_id,
                ' a ',
                NEW.estado_inmueble_id
            )
        );
    END IF;
END$$

DELIMITER ;

UPDATE inmuebles
SET estado_inmueble_id = 'EI02'
WHERE inmueble_id = 'I003';




DELIMITER $$

CREATE TRIGGER trg_nuevo_contrato
AFTER INSERT ON contratos
FOR EACH ROW
BEGIN
    INSERT INTO logs_movimientos (
        nombre_del_movimiento,
        nombre_de_la_tabla,
        descripcion
    )
    VALUES (
        'NUEVO_CONTRATO',
        'contratos',
        CONCAT(
            'Contrato ', NEW.contrato_id,
            ' creado para inmueble ',
            NEW.inmueble_id,
            ' cliente ',
            NEW.cliente_id
        )
    );
END$$

DELIMITER ;


INSERT INTO contratos VALUES
('CT003','TC02',1,'2025-04-01','2026-03-31',14400000,'C003','I003','A001');


SELECT * FROM logs_movimientos;


-- REVISAR

-- hacer un trigger que me verificque que este el precio en venta o arriendo