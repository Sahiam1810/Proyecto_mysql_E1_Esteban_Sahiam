USE inmobiliaria;

-- ADMIN todos los permisos

CREATE USER IF NOT EXISTS 'admin_inmobiliaria'@'localhost'
IDENTIFIED BY 'Admin@Inmo2025!';

GRANT ALL PRIVILEGES ON inmobiliaria.*
TO 'admin_inmobiliaria'@'localhost'
WITH GRANT OPTION;

-- Agente inmobiliario Puede ver y gestionar inmuebles, crear contratos, consultar pagos y clientes. No puede eliminar (trazabilidad) ni acceder a reportes financieros internos o `error_logs`.

CREATE USER IF NOT EXISTS 'agente_user'@'localhost'
IDENTIFIED BY 'Agente@Inmo2025!';

GRANT SELECT, INSERT, UPDATE ON inmobiliaria.inmuebles TO 'agente_user'@'localhost';
GRANT SELECT, INSERT ON inmobiliaria.contratos TO 'agente_user'@'localhost';
GRANT SELECT ON inmobiliaria.pagos TO 'agente_user'@'localhost';
GRANT SELECT ON inmobiliaria.clientes TO 'agente_user'@'localhost';
GRANT SELECT ON inmobiliaria.personas TO 'agente_user'@'localhost';
GRANT SELECT ON inmobiliaria.logs_movimientos TO 'agente_user'@'localhost';
GRANT SELECT ON inmobiliaria.v_contratos_activos TO 'agente_user'@'localhost';


-- CONTADOR solo pueder ver datos no puede actualizar ni eliminar nada

CREATE USER IF NOT EXISTS 'contador_user'@'localhost'
IDENTIFIED BY 'Contador@Inmo2025!';

GRANT SELECT ON inmobiliaria.pagos TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.contratos TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.facturas TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.reporte_pagos_pendientes TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.inmuebles TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.logs_movimientos TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.tipos_inmuebles TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.estados_inmuebles TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.v_pagos_pendientes_y_vencidos TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.calcular_comision_venta TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.deuda_contrato_arriendo TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.total_inmuebles_disponibles TO 'contador_user'@'localhost';


-- Cliente solo puede leer, inmuebles, contratos pagos

CREATE USER IF NOT EXISTS 'cliente_user'@'localhost'
IDENTIFIED BY 'Cliente@Inmo2025!';

-- Inmuebles via vista (ya incluye tipo, estado, ciudad, agente internamente)
GRANT SELECT ON inmobiliaria.v_inmuebles_disponibles TO 'cliente_user'@'localhost';

GRANT SELECT ON inmobiliaria.contratos TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.tipos_contratos TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.estados_contratos TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.pagos TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.estados_pagos TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.facturas TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.estados_facturacion TO 'cliente_user'@'localhost';


-- agente red  Solo puede conectarse desde la red interna de la oficina (`192.168.1.x`).

CREATE USER IF NOT EXISTS 'agente_red'@'192.168.1.%'
IDENTIFIED BY 'AgenteRed@Inmo2025!';

GRANT SELECT, INSERT, UPDATE ON inmobiliaria.inmuebles TO 'agente_red'@'192.168.1.%';
GRANT SELECT, INSERT ON inmobiliaria.contratos TO 'agente_red'@'192.168.1.%';
GRANT SELECT ON inmobiliaria.pagos TO 'agente_red'@'192.168.1.%';
GRANT SELECT ON inmobiliaria.clientes TO 'agente_red'@'192.168.1.%';
GRANT SELECT ON inmobiliaria.personas TO 'agente_red'@'192.168.1.%';
GRANT SELECT ON inmobiliaria.logs_movimientos TO 'agente_red'@'192.168.1.%';
GRANT SELECT ON inmobiliaria.v_contratos_activos TO 'agente_red'@'192.168.1.%';


-- Verificar permisos asignados

SHOW GRANTS FOR 'agente_user'@'localhost';
SHOW GRANTS FOR 'contador_user'@'localhost';
SHOW GRANTS FOR 'cliente_user'@'localhost';

-- Aplicar cambios
FLUSH PRIVILEGES;
