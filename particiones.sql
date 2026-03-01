-- ============================================================
-- SISTEMA DE GESTIÓN INMOBILIARIA
-- Archivo: particiones.sql
-- Descripción: Particionamiento de tablas de alto crecimiento
--
-- IMPORTANTE — ORDEN DE EJECUCIÓN:
--   Este archivo reemplaza la definición de las tablas 'pagos'
--   y 'logs_movimientos' que están en tablas.sql.
--   Ejecutar este archivo EN LUGAR de esas dos tablas.
--
--   Si ya ejecutaste tablas.sql, primero elimina las tablas:
--
--       SET FOREIGN_KEY_CHECKS = 0;
--       DROP TABLE pagos;
--       DROP TABLE logs_movimientos;
--       SET FOREIGN_KEY_CHECKS = 1;
--
--   Luego ejecuta este archivo y vuelve a correr inserts.sql.
-- ============================================================

USE inmobiliaria;

-- ============================================================
-- TABLA: pagos (versión particionada)
--
-- MOTIVO DEL PARTICIONAMIENTO:
--   Es la tabla de mayor crecimiento del sistema. Un contrato
--   de arriendo genera 12 pagos por año. Con 100 contratos
--   activos, en 3 años hay ~3.600 filas solo de pagos de arriendo.
--   Las consultas SIEMPRE filtran por fecha:
--     - "pagos pendientes de este mes"
--     - "historial de pagos del año pasado"
--     - "deuda acumulada en 2025"
--   Con RANGE por año, MySQL aplica partition pruning y descarta
--   automáticamente las particiones irrelevantes. Una consulta
--   de 2026 solo toca p_2026, ignorando p_2024 y p_2025.
--
-- DECISIÓN TÉCNICA — FOREIGN KEYS:
--   MySQL NO permite particionar tablas que tengan FOREIGN KEY.
--   Por esta razón se eliminan las FK de esta tabla.
--   La integridad referencial queda garantizada por:
--     - El trigger before_insert_pago (valida contrato activo)
--     - Los procedimientos almacenados (usan IDs validados)
--   Esta es la práctica estándar para tablas particionadas
--   en MySQL con alto volumen de datos.
--
-- CLAVE PRIMARIA COMPUESTA:
--   MySQL exige que la columna de particionamiento sea parte
--   de la PRIMARY KEY. Por eso pasa de (pago_id) a
--   (pago_id, fecha_pago). Esto no afecta la unicidad del pago.
-- ============================================================

CREATE TABLE pagos (
    pago_id        VARCHAR(10)   NOT NULL,
    contrato_id    VARCHAR(10)   NOT NULL,
    fecha_pago     DATE          NOT NULL,
    monto          DECIMAL(15,2) NOT NULL,
    tipo_pago_id   VARCHAR(10)   NOT NULL,
    estado_pago_id VARCHAR(10)   NOT NULL,
    PRIMARY KEY (pago_id, fecha_pago)
)
PARTITION BY RANGE (YEAR(fecha_pago)) (
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    PARTITION p_2026 VALUES LESS THAN (2027),
    PARTITION p_2027 VALUES LESS THAN (2028),
    PARTITION p_2028 VALUES LESS THAN (2029),
    PARTITION p_max  VALUES LESS THAN MAXVALUE
);


-- ============================================================
-- TABLA: logs_movimientos (versión particionada)
--
-- MOTIVO DEL PARTICIONAMIENTO:
--   Cada operación del sistema escribe aquí: cambios de estado
--   de inmuebles, nuevos contratos, actualizaciones de pagos.
--   Es una tabla append-only (solo se inserta, nunca se modifica).
--   Crece indefinidamente con el uso del sistema.
--   Las auditorías siempre consultan por período:
--     - "¿qué cambios hubo en marzo?"
--     - "¿quién modificó inmuebles en 2025?"
--   Con RANGE por año, estas consultas solo tocan una partición.
--
-- VENTAJA ADICIONAL:
--   Al cierre de año, los logs históricos se archivan ejecutando:
--     ALTER TABLE logs_movimientos DROP PARTITION p_2024;
--   Esto es instantáneo vs DELETE de miles de filas.
-- ============================================================

CREATE TABLE logs_movimientos (
    id                    INT          NOT NULL AUTO_INCREMENT,
    nombre_del_movimiento VARCHAR(100),
    nombre_de_la_tabla    VARCHAR(100),
    descripcion           VARCHAR(200),
    fecha_hora            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usuario_db            VARCHAR(100) DEFAULT (CURRENT_USER()),

    PRIMARY KEY (id, fecha_hora)
)
PARTITION BY RANGE (YEAR(fecha_hora)) (
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    PARTITION p_2026 VALUES LESS THAN (2027),
    PARTITION p_2027 VALUES LESS THAN (2028),
    PARTITION p_2028 VALUES LESS THAN (2029),
    PARTITION p_max  VALUES LESS THAN MAXVALUE
);




SELECT
    PARTITION_NAME  AS particion,
    TABLE_ROWS      AS filas_estimadas
FROM INFORMATION_SCHEMA.PARTITIONS
WHERE TABLE_SCHEMA = 'inmobiliaria'
AND TABLE_NAME IN ('pagos', 'logs_movimientos')
ORDER BY TABLE_NAME, PARTITION_NAME;

