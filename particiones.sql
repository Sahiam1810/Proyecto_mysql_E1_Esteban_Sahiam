
USE inmobiliaria;

-- Particion a pagos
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


-- Particion a logs_movimientos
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


-- particion de rporte_pagos_pendientes

CREATE TABLE reporte_pagos_pendientes (
    reporte_id INT NOT NULL AUTO_INCREMENT,
    fecha_reporte DATE NOT NULL,
    contrato_id VARCHAR(10) NOT NULL,
    cliente_id VARCHAR(10) NOT NULL,
    inmueble_id VARCHAR(10) NOT NULL,
    tipo_contrato VARCHAR(20) NOT NULL,
    monto_pendiente DECIMAL(15,2) NOT NULL,
    cantidad_pagos INT NOT NULL,

    PRIMARY KEY (reporte_id, fecha_reporte)
)
PARTITION BY RANGE (YEAR(fecha_reporte)) (
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    PARTITION p_2026 VALUES LESS THAN (2027),
    PARTITION p_2027 VALUES LESS THAN (2028),
    PARTITION p_2028 VALUES LESS THAN (2029),
    PARTITION p_max  VALUES LESS THAN MAXVALUE
);

-- particion de facturas

CREATE TABLE facturas (
    factura_id VARCHAR(10) NOT NULL,
    contrato_id VARCHAR(10) NOT NULL,
    fecha_emision DATE NOT NULL DEFAULT (CURRENT_DATE),
    fecha_vencimiento DATE DEFAULT (CURRENT_DATE + INTERVAL 15 DAY),
    monto DECIMAL(15,2) NOT NULL,
    estado_factura_id VARCHAR(10) NOT NULL,

    PRIMARY KEY (factura_id, fecha_emision)
)
PARTITION BY RANGE (YEAR(fecha_emision)) (
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    PARTITION p_2026 VALUES LESS THAN (2027),
    PARTITION p_2027 VALUES LESS THAN (2028),
    PARTITION p_2028 VALUES LESS THAN (2029),
    PARTITION p_max  VALUES LESS THAN MAXVALUE
);