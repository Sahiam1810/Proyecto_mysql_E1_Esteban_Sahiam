-- ============================================================
-- SISTEMA DE GESTIÓN INMOBILIARIA
-- Archivo: creacionUsuarios.sql
-- Descripción: Creación de usuarios y asignación de privilegios
-- Principio: Mínimo privilegio — cada rol accede solo a lo necesario
-- ============================================================

USE inmobiliaria;

-- ============================================================
-- ROL 1: admin_inmobiliaria (Super Administrador)
--
-- ¿Por qué existe?
--   La inmobiliaria necesita un DBA con control total del sistema
--   para gestionar la estructura, crear usuarios, hacer respaldos
--   y resolver incidentes técnicos.
--
-- ¿Qué puede hacer?
--   Todo: CREATE, DROP, ALTER, INSERT, UPDATE, DELETE, GRANT.
--   Es el único con WITH GRANT OPTION (puede otorgar permisos).
--
-- Restricción de uso:
--   Solo para el administrador de base de datos. No debe usarse
--   para operaciones diarias de la inmobiliaria.
-- ============================================================



CREATE USER IF NOT EXISTS 'admin_inmobiliaria'@'localhost'
IDENTIFIED BY 'Admin@Inmo2025!';

GRANT ALL PRIVILEGES ON inmobiliaria.*
TO 'admin_inmobiliaria'@'localhost'
WITH GRANT OPTION;


-- ============================================================
-- ROL 2: agente_user (Agente Inmobiliario)
--
-- ¿Por qué existe?
--   Los agentes gestionan propiedades y contratos día a día.
--   Necesitan registrar nuevas propiedades, crear contratos y
--   consultar el historial de pagos de sus clientes.
--   No deben acceder a información financiera global ni modificar
--   datos de otros agentes.
--
-- ¿Qué puede hacer?
--   - Ver y registrar propiedades.
--   - Consultar y crear contratos.
--   - Ver el historial de pagos de sus contratos.
--   - Consultar clientes y personas.
--
-- ¿Qué NO puede hacer?
--   - Eliminar propiedades o contratos (trazabilidad).
--   - Acceder a error_logs ni reportes internos.
--   - Crear o modificar usuarios.
--   - Ver las comisiones de otros agentes.
-- ============================================================

CREATE USER IF NOT EXISTS 'agente_user'@'localhost'
IDENTIFIED BY 'Agente@Inmo2025!';

GRANT SELECT, INSERT, UPDATE ON inmobiliaria.inmuebles    TO 'agente_user'@'localhost';
GRANT SELECT, INSERT         ON inmobiliaria.contratos      TO 'agente_user'@'localhost';
GRANT SELECT                 ON inmobiliaria.pagos          TO 'agente_user'@'localhost';
GRANT SELECT                 ON inmobiliaria.clientes       TO 'agente_user'@'localhost';
GRANT SELECT                 ON inmobiliaria.personas       TO 'agente_user'@'localhost';
GRANT SELECT                 ON inmobiliaria.logs_movimientos  TO 'agente_user'@'localhost';



-- ============================================================
-- ROL 3: contador_user (Contador)
--
-- ¿Por qué existe?
--   El departamento contable necesita acceder al historial de
--   pagos, contratos y reportes de deuda para generar estados
--   financieros, auditorías y declaraciones de renta.
--   No debe poder modificar datos operativos de la inmobiliaria.
--
-- ¿Qué puede hacer?
--   - Consultar pagos y contratos (solo lectura).
--   - Ver los reportes de pagos pendientes.
--   - Acceder al historial de cambios de propiedades.
--   - Ejecutar las funciones de cálculo (comisión, deuda).
--
-- ¿Qué NO puede hacer?
--   - Insertar, actualizar ni eliminar ningún registro.
--   - Acceder a datos de personas o agentes directamente.
--   - Crear o modificar usuarios.
-- ============================================================

CREATE USER IF NOT EXISTS 'contador_user'@'localhost'
IDENTIFIED BY 'Contador@Inmo2025!';

GRANT SELECT ON inmobiliaria.pagos                       TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.contratos                   TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.reporte_pagos_pendientes    TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.inmuebles              TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.logs_movimientos TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.tipos_inmuebles TO 'contador_user'@'localhost';
GRANT SELECT ON inmobiliaria.estados_inmuebles TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.calcular_comision_venta      TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.deuda_contrato_arriendo       TO 'contador_user'@'localhost';
GRANT EXECUTE ON FUNCTION inmobiliaria.total_inmuebles_disponibles TO 'contador_user'@'localhost';


-- ============================================================
-- ROL 4: cliente_user (Portal de clientes — solo lectura)
--
-- ¿Por qué existe?
--   Los clientes deben poder consultar sus contratos activos
--   y el estado de sus pagos a través de un portal web o app.
--   No deben ver información de otros clientes ni datos internos.
--
-- ¿Qué puede hacer?
--   - Ver propiedades disponibles (para buscar qué arrendar/comprar).
--   - Consultar sus propios contratos (filtrado por app, no por BD).
--   - Ver el estado de sus pagos.
--
-- ¿Qué NO puede hacer?
--   - Modificar ningún dato.
--   - Ver datos de otros clientes, agentes o reportes internos.
--   - Acceder a tablas de auditoría o error_logs.
--
-- Nota: El filtrado por cliente específico se hace en la capa
-- de aplicación. En BD solo se restringe qué tablas puede ver.
-- ============================================================

CREATE USER IF NOT EXISTS 'cliente_user'@'localhost'
IDENTIFIED BY 'Cliente@Inmo2025!';

GRANT SELECT ON inmobiliaria.inmuebles TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.contratos   TO 'cliente_user'@'localhost';
GRANT SELECT ON inmobiliaria.pagos       TO 'cliente_user'@'localhost';


-- ============================================================
-- ROL 5: agente_red (Agente restringido por IP interna)
--
-- ¿Por qué existe?
--   Capa adicional de seguridad de red perimetral.
--   Este usuario solo puede conectarse desde la red interna
--   de la inmobiliaria (192.168.1.x). Un intento desde IP
--   externa es rechazado por MySQL antes de verificar contraseña.
--
-- Caso de uso:
--   Equipos de escritorio fijos en las oficinas de la empresa.
-- ============================================================

CREATE USER IF NOT EXISTS 'agente_red'@'192.168.1.%'
IDENTIFIED BY 'AgenteRed@Inmo2025!';

GRANT SELECT, INSERT, UPDATE ON inmobiliaria.inmuebles TO 'agente_red'@'192.168.1.%';
GRANT SELECT, INSERT         ON inmobiliaria.contratos   TO 'agente_red'@'192.168.1.%';
GRANT SELECT                 ON inmobiliaria.pagos       TO 'agente_red'@'192.168.1.%';
GRANT SELECT                 ON inmobiliaria.clientes    TO 'agente_red'@'192.168.1.%';
GRANT SELECT                 ON inmobiliaria.personas    TO 'agente_red'@'192.168.1.%';


-- ============================================================
-- Verificar permisos asignados
-- ============================================================

SHOW GRANTS FOR 'agente_user'@'localhost';
SHOW GRANTS FOR 'contador_user'@'localhost';
SHOW GRANTS FOR 'cliente_user'@'localhost';

-- Aplicar cambios
FLUSH PRIVILEGES;
