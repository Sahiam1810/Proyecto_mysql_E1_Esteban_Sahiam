
CREATE DATABASE IF NOT EXISTS inmobiliaria;

USE inmobiliaria;


CREATE TABLE personas (
    persona_id VARCHAR(10) PRIMARY KEY NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    cedula VARCHAR(20) NOT NULL UNIQUE,
    telefono VARCHAR(20) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    direccion VARCHAR(200) NOT NULL,
    fecha_nacimiento DATE NOT NULL
);

CREATE TABLE clientes (
    cliente_id VARCHAR(10)  PRIMARY KEY NOT NULL,
    persona_id VARCHAR(10)  NOT NULL,
    FOREIGN KEY (persona_id) REFERENCES personas(persona_id)
);

CREATE TABLE agentes (
    agente_id VARCHAR(10) PRIMARY KEY NOT NULL,
    persona_id VARCHAR(10) NOT NULL,
    comision_porcentaje DECIMAL(5, 2) NOT NULL DEFAULT 3.00,
    FOREIGN KEY (persona_id) REFERENCES personas(persona_id)
);

CREATE TABLE tipos_inmuebles(
    tipo_inmueble_id VARCHAR(10) PRIMARY KEY NOT NULL,
    nombre_tipo_inmueble VARCHAR(40) NOT NULL
);

CREATE TABLE estados_inmuebles(
    estado_inmueble_id VARCHAR(10) PRIMARY KEY NOT NULL,
    nombre_estado_inmueble VARCHAR(40) NOT NULL
);

CREATE TABLE ciudades(
    ciudad_id VARCHAR(10) PRIMARY KEY NOT NULL,
    nombre_ciudad VARCHAR(40) NOT NULL
);

CREATE TABLE inmuebles (
    inmueble_id VARCHAR(10) PRIMARY KEY NOT NULL,
    titulo VARCHAR(200) NOT NULL,
    tipo_inmueble_id VARCHAR(10) NOT NULL,
    estado_inmueble_id VARCHAR(10) NOT NULL,
    direccion VARCHAR(200) NOT NULL,
    ciudad_id VARCHAR(10) NOT NULL,
    area_m2 DECIMAL(10,2) NOT NULL CHECK(area_m2 > 0),
    habitaciones INT DEFAULT NULL,
    banos INT DEFAULT NULL,
    precio_venta DECIMAL(15,2)  DEFAULT NULL,
    precio_arriendo DECIMAL(15,2)  DEFAULT NULL,
    agente_id VARCHAR(10) NOT NULL,
    fecha_registro DATE NOT NULL DEFAULT (CURRENT_DATE),
    FOREIGN KEY (agente_id) REFERENCES agentes(agente_id),
    FOREIGN KEY (tipo_inmueble_id) REFERENCES tipos_inmuebles(tipo_inmueble_id),
    FOREIGN KEY (estado_inmueble_id) REFERENCES estados_inmuebles(estado_inmueble_id),
    FOREIGN KEY (ciudad_id) REFERENCES ciudades(ciudad_id)
);

CREATE TABLE tipos_contratos(
    tipo_contrato_id VARCHAR(10)   PRIMARY KEY NOT NULL,
    nombre_tipo_contrato VARCHAR(100) NOT NULL
);

CREATE TABLE estados_contratos(
    estado_contrato_id TINYINT PRIMARY KEY,
    nombre_estado VARCHAR(20) NOT NULL
);

CREATE TABLE contratos (
    contrato_id VARCHAR(10)   PRIMARY KEY NOT NULL,
    tipo_contrato_id VARCHAR(10) NOT NULL,
    estado_contrato_id TINYINT DEFAULT 1,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE DEFAULT NULL,
    valor_total DECIMAL(15,2) NOT NULL,
    cliente_id VARCHAR(10) NOT NULL,
    inmueble_id VARCHAR(10) NOT NULL,
    agente_id VARCHAR(10) NOT NULL,
    FOREIGN KEY (tipo_contrato_id) REFERENCES tipos_contratos(tipo_contrato_id),
    FOREIGN KEY (cliente_id) REFERENCES clientes(cliente_id),
    FOREIGN KEY (inmueble_id) REFERENCES inmuebles(inmueble_id),
    FOREIGN KEY (agente_id) REFERENCES agentes(agente_id),
    FOREIGN KEY (estado_contrato_id) REFERENCES estados_contratos(estado_contrato_id)
);


CREATE TABLE tipos_pagos (
    tipo_pago_id VARCHAR(10)   PRIMARY KEY NOT NULL,
    nombre_tipo_pago VARCHAR(40) NOT NULL
    );

CREATE TABLE estados_pagos(
    estado_pago_id VARCHAR(10)   PRIMARY KEY NOT NULL,
    nombre_estado_pago VARCHAR(40) NOT NULL
);

CREATE TABLE pagos (
    pago_id VARCHAR(10) PRIMARY KEY NOT NULL,
    contrato_id VARCHAR(10) NOT NULL,
    fecha_pago DATE NOT NULL,
    monto DECIMAL(15,2) NOT NULL,
    tipo_pago_id VARCHAR(10) NOT NULL,
    estado_pago_id VARCHAR(10) NOT NULL,
    FOREIGN KEY (contrato_id) REFERENCES contratos(contrato_id),
    FOREIGN KEY (tipo_pago_id) REFERENCES tipos_pagos(tipo_pago_id),
    FOREIGN KEY (estado_pago_id) REFERENCES estados_pagos(estado_pago_id)
);

CREATE TABLE estados_facturacion(
    estado_factura_id VARCHAR(10) PRIMARY KEY NOT NULL,
    nombre_estado_factura VARCHAR(40) NOT NULL
);

CREATE TABLE facturas (
    factura_id VARCHAR(10) PRIMARY KEY NOT NULL,
    contrato_id VARCHAR(10) NOT NULL,
    fecha_emision DATE NOT NULL DEFAULT (CURRENT_DATE),
    fecha_vencimiento DATE DEFAULT (CURDATE() + INTERVAL 15 DAY),
    monto DECIMAL(15,2) NOT NULL,
    estado_factura_id VARCHAR(10) NOT NULL,
    FOREIGN KEY (contrato_id) REFERENCES contratos(contrato_id),
    FOREIGN KEY (estado_factura_id) REFERENCES estados_facturacion(estado_factura_id)
);

CREATE TABLE error_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre_del_procedimiento  VARCHAR(100),
    nombre_de_la_tabla VARCHAR(100),
    codigo_de_error INT,
    error_message VARCHAR(1000),
    fecha_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    mensaje_enviado VARCHAR(500)
);

CREATE TABLE logs_movimientos(
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre_del_movimiento  VARCHAR(100),
    nombre_de_la_tabla VARCHAR(100),
    descripcion VARCHAR(200),
    fecha_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    usuario_db VARCHAR(100) DEFAULT (CURRENT_USER())
);

CREATE TABLE reporte_pagos_pendientes (
    reporte_id INT AUTO_INCREMENT PRIMARY KEY,
    fecha_reporte   DATE NOT NULL,
    contrato_id VARCHAR(10)   NOT NULL,
    cliente_id VARCHAR(10)   NOT NULL,
    inmueble_id VARCHAR(10)   NOT NULL,
    tipo_contrato   VARCHAR(20)   NOT NULL,
    monto_pendiente DECIMAL(15,2) NOT NULL,
    cantidad_pagos  INT           NOT NULL
);

