# Sistema de Gestión Inmobiliaria — MySQL

## Proyecto_mysql_E1_Esteban_Sahiam

Base de datos relacional para gestionar el portafolio de propiedades, clientes, contratos y pagos de una inmobiliaria. Diseñada con normalización hasta 3FN, seguridad por roles, automatización mediante triggers y eventos, y optimización mediante índices y particionamiento.

---

## Tabla de contenidos

1. [Estructura de archivos](#estructura-de-archivos)
2. [Orden de ejecución](#orden-de-ejecución)
3. [Modelo Entidad-Relación](#modelo-entidad-relación)
4. [Normalización: de 1FN a 3FN](#normalización-de-1fn-a-3fn)
5. [Diseño de tablas — decisiones y justificaciones](#diseño-de-tablas)
6. [Funciones personalizadas (UDFs)](#funciones-personalizadas-udfs)
7. [Triggers](#triggers)
8. [Procedimientos almacenados](#procedimientos-almacenados)
9. [Vistas](#vistas)
10. [Usuarios y privilegios](#usuarios-y-privilegios)
11. [Índices — justificación de cada uno](#índices)
12. [Particionamiento](#particionamiento)
13. [Eventos programados](#eventos-programados)
14. [Guía de pruebas paso a paso](#guía-de-pruebas-paso-a-paso)

---

## Estructura de archivos

```
inmobiliaria/
├── tablas.sql           → Creación de todas las tablas
├── inserts.sql          → Datos de prueba
├── funciones.sql        → 3 funciones UDF
├── triggers.sql         → 6 triggers de validación y auditoría
├── procedimientos.sql   → 6 procedimientos almacenados
├── indices.sql          → Índices de optimización
├── particiones.sql      → Redefinición de pagos y logs_movimientos con particionamiento
├── creacionUsuarios.sql → Usuarios y privilegios por rol
└── evento.sql           → Eventos programados mensuales
├── vistas.sql           → Vistas creadas
└── README.md            → Documentacion completa
└── imagenes             → Imagenes que se muestran a travez de la documentacion
    └── diagramaER.png
```

---

## Orden de ejecución

Ejecutar los archivos en este orden estricto. Cada paso depende del anterior.

```
1. tablas.sql              → Crea la estructura base
2. particiones.sql         → Reemplaza pagos y logs_movimientos con versiones particionadas (*)
3. inserts.sql             → Carga datos de prueba
4. funciones.sql           → Crea las UDFs (dependen de las tablas y datos)
5. triggers.sql            → Crea los triggers (dependen de las tablas)
6. procedimientos.sql      → Crea los procedimientos (dependen de funciones y triggers)
7. indices.sql             → Crea los índices (las tablas deben existir)
8. vistas.sql              → Crea las vistas
9. creacionUsuarios.sql    → Crea usuarios (la base de datos debe existir)
10. evento.sql              → Crea los eventos (dependen de tablas y funciones)
```

> **(\*) Importante sobre `particiones.sql`:** Este archivo reemplaza las tablas `pagos` y `logs_movimientos` de `tablas.sql`. Si ya ejecutaste `tablas.sql`, antes de ejecutar `particiones.sql` debes eliminar esas dos tablas y Luego ejecuta `particiones.sql` y después `inserts.sql` nuevamente.

---

## Modelo Entidad-Relación

> ![alt text](imagenes/diagramaER.png)

Tablas sueltas:

> ![alt text](imagenes/tablasLogs.png)

Vistas:

> ![alt text](imagenes/vistas.png)

---

## Normalización: de 1FN a 3FN

> ![alt text](imagenes/normalizacion1.png)
> ![alt text](imagenes/normalizacion2.png)


### Primera Forma Normal (1FN)

**Regla:** Todos los valores deben ser atómicos (no grupos repetidos, no listas en una celda).

**Problemas identificados en la tabla sin normalizar:**
- Un contrato puede tener múltiples pagos — eso crearía filas repetidas o listas en celdas.
- Los datos del cliente (nombre, cédula, teléfono) se repetirían en cada fila del mismo cliente.

**Solución aplicada:**
- Se separó `pagos` en su propia tabla con una fila por pago.
- Se identificaron claves primarias para cada entidad: `contrato_id`, `pago_id`, `inmueble_id`.
- Cada columna contiene un solo valor (no hay "Carlos / Laura" en una celda).

**Resultado:** Tablas con PK definida, valores atómicos, sin grupos repetidos.

---

### Segunda Forma Normal (2FN)

**Regla:** Todos los atributos no-clave deben depender de **toda** la clave primaria.

**Problemas identificados:**
- Si se hubiera usado una PK compuesta `(contrato_id, pago_id)` en pagos, el `monto_total_contrato` dependería solo de `contrato_id`, no del pago específico — dependencia parcial.


**Solución aplicada:**
- Todas las claves primarias son simples (`contrato_id`, `pago_id`, `inmueble_id`), por lo que la 2FN se cumple automáticamente.
- Los atributos de cada tabla dependen completamente de su PK:
  - `monto` en `pagos` depende de `pago_id`.
  - `valor_total` en `contratos` depende de `contrato_id`.
  - `precio_venta` en `inmuebles` depende de `inmueble_id`.

**Resultado:** Sin dependencias parciales en ninguna tabla.

---

### Tercera Forma Normal (3FN)

**Regla:** Ningún atributo no-clave debe depender de otro atributo no-clave (no dependencias transitivas).

**Problemas identificados antes de aplicar 3FN:**

| Atributo problemático | Dependía de | Debía depender de |
|---|---|---|
| `nombre_ciudad` | `ciudad_id` (no-clave) | `ciudad_id` como PK propia |
| `nombre_tipo_inmueble` | `tipo_inmueble_id` (no-clave) | `tipo_inmueble_id` como PK propia |
| `nombre_estado_contrato` | `estado_contrato_id` (no-clave) | `estado_contrato_id` como PK propia |
| `nombre_tipo_pago` | `tipo_pago_id` (no-clave) | `tipo_pago_id` como PK propia |
| `nombre_estado_pago` | `estado_pago_id` (no-clave) | `estado_pago_id` como PK propia |
| `comision_porcentaje` | `agente_id` en tabla contratos | Pertenece a la tabla `agentes` |

**Solución aplicada:** Se crearon tablas catálogo independientes para eliminar todas las dependencias transitivas:

```
tipos_inmuebles    → almacena Casa, Apartamento, Local
estados_inmuebles  → almacena Disponible, Arrendado, Vendido
ciudades           → almacena Cúcuta, Villa del Rosario, Los Patios
tipos_contratos    → almacena Venta, Arriendo
estados_contratos  → almacena Activo, Finalizado, Cancelado, Suspendido
tipos_pagos        → almacena Efectivo, Transferencia, Consignación
estados_pagos      → almacena Pagado, Pendiente, Vencido
estados_facturacion→ almacena Emitida, Pagada, Anulada
```

**Resultado:** Cada tabla contiene solo atributos que dependen directamente de su PK. Si la inmobiliaria agrega una nueva ciudad o un nuevo tipo de inmueble, solo modifica una tabla catálogo sin tocar la estructura principal.

---

## Diseño de tablas

### Patrón de generalización: `personas` → `clientes` y `agentes`

Esta es la decisión de diseño más importante del modelo.

**El problema:** Un agente y un cliente comparten los mismos datos personales: nombre, apellido, cédula, teléfono, email, dirección, fecha de nacimiento. Si se crearan tablas separadas con esos campos duplicados, se violaría la 3FN y se crearía redundancia.

**La solución:** Una tabla `personas` centraliza todos los datos personales. Las tablas `clientes` y `agentes` solo guardan su ID propio y una referencia a `persona_id`.

```
personas (persona_id, nombre, apellido, cedula, telefono, email, direccion, fecha_nacimiento)
    ↑                    ↑
clientes (cliente_id, persona_id)     agentes (agente_id, persona_id, comision_porcentaje)
```

**Ventajas:**
- Si una persona es tanto cliente como agente, sus datos personales existen una sola vez.
- Si cambia el teléfono, se actualiza en un solo lugar.
- `comision_porcentaje` vive en `agentes` porque es un atributo exclusivo del rol de agente, no de la persona.

---

### Tablas catálogo

Las tablas `tipos_inmuebles`, `estados_inmuebles`, `ciudades`, `tipos_contratos`, `estados_contratos`, `tipos_pagos`, `estados_pagos` y `estados_facturacion` son tablas de referencia.

**Por qué no usar ENUM:** Se eligieron tablas catálogo en lugar de columnas ENUM porque:
- Permiten agregar nuevos valores sin hacer `ALTER TABLE`.
- Permiten tener nombres descriptivos que se pueden cambiar sin afectar el código.
- Son consultables con JOIN para mostrar etiquetas legibles.
- Soportan atributos adicionales en el futuro (descripción, color, ícono, etc).

---

### Decisiones específicas de columnas

| Tabla | Columna | Tipo | Razón |
|---|---|---|---|
| `inmuebles` | `area_m2` | `DECIMAL(10,2) CHECK > 0` | Área nunca puede ser negativa ni cero |
| `inmuebles` | `habitaciones` | `INT DEFAULT NULL` | Un local comercial no tiene habitaciones |
| `inmuebles` |  `banos` | `INT DEFAULT NULL` | Un local comercial podria no tener baño |
| `inmuebles` | `precio_venta`, `precio_arriendo` | `DECIMAL(15,2) DEFAULT NULL` | Un inmueble puede ser para venta, para arriendo o incluso para ambos |
| `contratos` | `fecha_fin` | `DATE DEFAULT NULL` | Los contratos de venta no tienen fecha de fin |
| `agentes` | `comision_porcentaje` | `DECIMAL(5,2) DEFAULT 3.00` | Comisión estándar del mercado inmobiliario |
| `facturas` | `fecha_vencimiento` | `DEFAULT (CURDATE() + INTERVAL 15 DAY)` | Las facturas vencen 15 días después de emisión por defecto |
| `error_logs`, `logs_movimientos` | `fecha_hora` | `TIMESTAMP DEFAULT CURRENT_TIMESTAMP` | Registro automático de cuándo ocurrió cada evento |
| `logs_movimientos` | `usuario_db` | `DEFAULT (CURRENT_USER())` | Auditoría de qué usuario MySQL ejecutó la operación |

---

### Tablas de auditoría y control

**`logs_movimientos`** registra todas las operaciones exitosas del sistema: cambios de estado de inmuebles, creación de contratos, actualizaciones de pagos, finalizaciones. Es el historial de negocio.

**`error_logs`** registra todos los errores de negocio y técnicos: contratos no encontrados, montos inválidos, inmuebles no disponibles, excepciones SQL. Permite diagnosticar problemas sin revisar código.

**`reporte_pagos_pendientes`** es una tabla de reportes, no operativa. El evento mensual la llena con un snapshot del estado de deuda de cada contrato activo. Sirve para que el contador consulte historial financiero sin recalcular.

---

## Funciones

[text](funciones.sql)

### `calcular_comision_venta(p_contrato_id)`

Calcula la comisión del agente para un contrato de tipo Venta.

**Lógica:**
1. Busca el `valor_total` del contrato y el `comision_porcentaje` del agente mediante un JOIN entre `contratos`, `agentes` y `tipos_contratos`.
2. Filtra solo contratos de tipo `'Venta'` — si se pasa un contrato de arriendo, el SELECT no devuelve filas y las variables quedan NULL.
3. Valida si las variables son NULL (contrato no existe o no es de venta) y retorna 0.
4. Calcula: `comision = valor_total * porcentaje / 100`.


```sql
SELECT calcular_comision_venta('CT002');
-- Resultado esperado: 7500000.00 (250,000,000 × 3%)
```

---

### `deuda_contrato_arriendo(p_contrato_id)`

Calcula la deuda pendiente de un contrato de tipo Arriendo.

**Lógica:**
1. Verifica que el contrato sea de tipo `'Arriendo'`. Si no lo es, retorna 0.
2. Obtiene el `valor_total` del contrato.
3. Suma todos los pagos con `estado_pago_id = 'EP01'` (Pagado) usando `IFNULL(SUM(monto), 0)`.
4. Retorna `valor_total - total_pagado`.

**Por qué `IFNULL` en el SUM:** La función `SUM()` devuelve `NULL` cuando no encuentra filas. Sin `IFNULL`, la resta `valor_total - NULL` daría `NULL` en lugar de `valor_total`. Con `IFNULL(SUM(monto), 0)` se garantiza que el resultado sea siempre numérico.

```sql
SELECT deuda_contrato_arriendo('CT001');
-- Con 1 pago pagado de $1,200,000 sobre un contrato de $14,400,000:
-- Resultado esperado: 13200000.00
```

---

### `total_inmuebles_disponibles(p_tipo)`

Cuenta los inmuebles disponibles de un tipo específico.

**Lógica:** JOIN entre `inmuebles`, `tipos_inmuebles` y `estados_inmuebles`, filtrando por el nombre del tipo y `estado_inmueble_id = 'EI01'` (Disponible).

```sql
SELECT total_inmuebles_disponibles('Casa');
-- Resultado esperado: 1
```

---

## Triggers

[text](triggers.sql)


### `trg_cambio_estado_inmueble` — AFTER UPDATE ON inmuebles

**Cuándo se activa:** Cada vez que se actualiza la tabla `inmuebles`.

**Qué hace:** Si el `estado_inmueble_id` cambió (verifica `OLD <> NEW`), consulta los nombres legibles de los estados en `estados_inmuebles` y registra el cambio en `logs_movimientos` con la descripción `'Inmueble I001 cambio de "Disponible" a "Arrendado"'`.

#### Por qué AFTER y no BEFORE: Se usa AFTER porque necesitamos que el cambio ya haya ocurrido para registrarlo como hecho consumado. Con BEFORE el cambio podría aún no haberse aplicado.
---

### `trg_nuevo_contrato` — AFTER INSERT ON contratos

**Cuándo se activa:** Cada vez que se inserta un nuevo contrato.

**Qué hace dos cosas:**
1. Registra en `logs_movimientos` el evento `'NUEVO_CONTRATO'` con el ID del contrato, inmueble y cliente.
2. Actualiza el estado del inmueble según el tipo de contrato: si es `'Arriendo'` → `EI02` (Arrendado), si es `'Venta'` → `EI03` (Vendido). Este UPDATE activa a su vez el `trg_cambio_estado_inmueble`.

---

### `trg_inmueble_nuevamente_disponible` — AFTER UPDATE ON contratos

**Cuándo se activa:** Cuando se actualiza el estado de un contrato.

**Qué hace:** Si el contrato estaba Activo (1) y pasa a Finalizado (2) o Cancelado (3), Y es de tipo Arriendo, entonces devuelve el inmueble a Disponible (`EI01`) y registra el evento en `logs_movimientos`. Las ventas no devuelven el inmueble a disponible porque una propiedad vendida no vuelve al portafolio.

---

### `trg_no_reactivar_contrato` — BEFORE UPDATE ON contratos

**Cuándo se activa:** Antes de cualquier UPDATE en contratos.

**Qué hace:** Si el contrato estaba en estado Finalizado (2) o Cancelado (3) y se intenta volver a Activo (1), lanza un `SIGNAL SQLSTATE '45000'` con mensaje de error. Esto previene reactivaciones accidentales — un contrato cerrado es un documento legal que no debe reabrirse.

---

### `trg_validar_precio_inmueble_insert` — BEFORE INSERT ON inmuebles

**Qué hace:** Validan que el inmueble tenga al menos un precio definido (venta o arriendo). Si ambos son NULL, lanzan `SIGNAL SQLSTATE '45000'`.

**Por qué BEFORE y no AFTER:** La validación debe ocurrir antes de que el dato entre a la tabla. Con AFTER el dato ya estaría insertado y habría que hacer un DELETE para revertirlo.

---

## Procedimientos almacenados

[text](procedimeintos.sql)

Todos los procedimientos siguen el mismo patrón de seguridad:

```
1. DECLARE EXIT HANDLER FOR SQLEXCEPTION → captura errores técnicos de MySQL
2. Validaciones de negocio → registran en error_logs si fallan
3. START TRANSACTION
4. PREPARE / EXECUTE / DEALLOCATE → previene inyección SQL
5. ROW_COUNT() capturado ANTES de DEALLOCATE
6. INSERT en logs_movimientos → registra operación exitosa
7. COMMIT
```

| Procedimiento | Operación | Valida | Log |
|---|---|---|---|
| `registrar_pago` | INSERT en pagos | Contrato activo, monto > 0 | `REGISTRO_PAGO` |
| `crear_contrato` | INSERT en contratos | Inmueble disponible | trigger lo registra |
| `actualizar_estado_pago` | UPDATE en pagos | Pago existe | `ACTUALIZACION_PAGO` |
| `actualizar_estado_inmueble` | UPDATE en inmuebles | Inmueble existe | trigger lo registra |
| `obtener_deuda_cliente` | SELECT con función | Cliente existe | — (solo lectura) |
| `finalizar_contrato` | UPDATE estado contrato | Contrato activo | `FINALIZAR_CONTRATO` + trigger |

**Por qué `PREPARE / EXECUTE / DEALLOCATE`:** Las consultas preparadas separan el código SQL de los datos del usuario. Sin esto, un parámetro malicioso como `'; DROP TABLE contratos; --` podría ejecutarse como SQL. Con PREPARE el parámetro es tratado siempre como dato, nunca como código.

---

## Vistas

> [text](vitas.sql)

### `v_inmuebles_disponibles`

Esta vista nos muestra los inmuebles disponibles con nombres legibles (tipo, ciudad, agente).

- Caso de uso: portal de búsqueda para clientes y agentes.

### `v_contratos_activos`

Esta vista nos muestra los contactos activos con cliente, inmueble y agente legibles

- Caso de uso: panel de gestión del agente y del contador.

### `v_pagos_pendientes_y_vencidos`

Esta vista nos muestra los pagos sin cobrar con nombre del cliente e inmueble

- gestión de cobranza para contador y agente.

---

## Usuarios y privilegios

[text](creacionUsuarios.sql)

El principio aplicado es **mínimo privilegio**: cada usuario accede únicamente a lo que necesita para su función. Ningún usuario operativo tiene permisos de estructura (CREATE, DROP, ALTER).

### `admin_inmobiliaria`@`localhost`

DBA del sistema. Tiene `ALL PRIVILEGES WITH GRANT OPTION` — es el único que puede crear usuarios y modificar la estructura. No debe usarse para operaciones diarias.

### `agente_user`@`localhost`

Representa a los agentes inmobiliarios. Puede ver y gestionar inmuebles, crear contratos, consultar pagos y clientes. No puede eliminar (trazabilidad) ni acceder a reportes financieros internos o `error_logs`.

### `contador_user`@`localhost`

Solo lectura sobre datos financieros: pagos, contratos, reportes, logs y tablas de catálogo de inmuebles. Puede ejecutar las tres funciones UDF para calcular comisiones y deudas. No puede modificar ningún dato.

### `cliente_user`@`localhost`

Portal de clientes. Solo lectura sobre inmuebles, contratos y pagos. El filtrado por cliente específico se hace en la capa de aplicación — en la base de datos solo se restringe qué tablas puede ver.

### `agente_red`@`192.168.1.%`

Mismos permisos que `agente_user` pero restringido por IP de red. Solo puede conectarse desde la red interna de la oficina (`192.168.1.x`). MySQL rechaza la conexión desde cualquier IP externa antes de verificar la contraseña.

---

## Índices

[text](indices.sql)

### Criterio de selección

Se crearon índices únicamente en columnas que aparecen frecuentemente en cláusulas `WHERE`, `JOIN` o `ORDER BY`. Se priorizaron índices compuestos sobre índices simples cuando las consultas filtran por dos columnas simultáneamente.


### Índices en `contratos`

| Índice | Columna(s) | Justificación |
|---|---|---|
| `idx_contratos_cliente` | `cliente_id` | Consultas frecuentes: "contratos de este cliente" |
| `idx_contratos_inmueble` | `inmueble_id` | Verifica si un inmueble ya tiene contrato activo |
| `idx_contratos_agente` | `agente_id` | Reportes por agente |
| `idx_contratos_estado` | `estado_contrato_id` | Filtrar contratos activos (el evento lo usa) |
| `idx_contratos_tipo` | `tipo_contrato_id` | Separar arriendos de ventas |

### Índices en `pagos`

| Índice | Columna(s) | Justificación |
|---|---|---|
| `idx_pagos_fecha` | `fecha_pago` | Reportes por período |
| `idx_pagos_contrato_estado` | `contrato_id, estado_pago_id` | Optimiza `deuda_contrato_arriendo()` y el evento mensual. Reemplaza los índices simples de cada columna por separado |

### Índices en `inmuebles`

| Índice | Columna(s) | Justificación |
|---|---|---|
| `idx_inmuebles_ciudad` | `ciudad_id` | Búsquedas por ciudad |
| `idx_inmuebles_estado_tipo` | `estado_inmueble_id, tipo_inmueble_id` | Optimiza `total_inmuebles_disponibles()` y la búsqueda del catálogo de propiedades disponibles por tipo |

### Índices en `facturas`

| Índice | Columna(s) | Justificación |
|---|---|---|
| `idx_facturas_contrato` | `contrato_id` | JOIN frecuente con contratos |
| `idx_facturas_estado` | `estado_factura_id` | Filtrar facturas pendientes/vencidas |

---

## Particionamiento

[text](particiones.sql)

### Tablas paticionadas: 

        - Pagos
        - logs_movimientos
        - reporte_pagos_pendientes
        - facturas

Se eligieron estas tablas porque son las de **mayor crecimiento** en el sistema:

- **`pagos`**: Un contrato de arriendo genera 12 pagos por año. Con 50 contratos activos, en 5 años hay 3.000 filas solo de pagos de arriendo. Las consultas siempre filtran por período ("pagos del mes", "deuda del año pasado").

- **`logs_movimientos`**: Solo se insertan registros, nunca se modifican. Cada trigger escribe aquí. Crece indefinidamente y solo se consulta para auditorías por período.

- **`reporte_pagos_pendientes`**: El evento mensual inserta una fila por contrato con deuda. Con 30 contratos activos, en 5 años acumula 1.800 filas. Las consultas siempre son por período: "¿cuánto debían en marzo 2025?".

- **`facturas`**: El evento generar_facturacion_mensual inserta una factura por contrato activo cada mes. Las consultas siempre filtran por período ("facturas del mes", "vencidas este año").


### ¿Por qué NO se particionaron las demás tablas?

- **`contratos`**, **`inmuebles`**, **`personas`**, **`clientes`**, **`agentes`**: Son tablas de catálogo o de baja cardinalidad. Una inmobiliaria mediana maneja cientos, no millones de contratos. El costo de mantenimiento del particionamiento no justifica el beneficio.


### Tipo de particionamiento: RANGE por año

```sql
PARTITION BY RANGE (YEAR(fecha_pago)) (
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    ...
    PARTITION p_max  VALUES LESS THAN MAXVALUE
)
```

**Partition pruning:** MySQL detecta automáticamente que una consulta como `WHERE fecha_pago BETWEEN '2025-01-01' AND '2025-12-31'` solo necesita leer la partición `p_2025`. Las demás particiones se descartan sin leerlas.


### Restricción técnica: Foreign Keys

MySQL no permite particionar tablas que tengan FOREIGN KEY. Por eso en `pagos` se eliminaron las FK a `contratos`, `tipos_pagos` y `estados_pagos`. La integridad referencial queda garantizada por los procedimientos almacenados (que validan antes de insertar) y los triggers (que validan el contrato activo).

### Clave primaria compuesta

MySQL exige que la columna de particionamiento sea parte de la PRIMARY KEY:
```sql
PRIMARY KEY (pago_id, fecha_pago)   -- en lugar de solo PRIMARY KEY (pago_id)
```
Esto no afecta la unicidad del pago — `pago_id` sigue siendo único, pero la PK incluye `fecha_pago` para cumplir el requisito de particionamiento.

---

## Eventos programados

[text](evento.sql)

### `ev_reporte_pagos_pendientes` — Cada mes el día 1

Genera un snapshot mensual de la deuda pendiente de todos los contratos de arriendo activos. Inserta en `reporte_pagos_pendientes` usando la función `deuda_contrato_arriendo()` para calcular la deuda de cada contrato.

**Por qué es útil:** El contador puede consultar `reporte_pagos_pendientes` y ver la evolución histórica de la cartera. Si en junio la deuda de un cliente era $3.6M y en julio bajó a $2.4M, eso queda registrado aunque los pagos individuales de la tabla `pagos` ya hayan sido marcados como pagados.

### `generar_facturacion_mensual` — Cada mes el día 1 a las 00:10

Genera automáticamente una factura por cada contrato de arriendo activo que no tenga factura del mes actual. Usa `NOT EXISTS` para evitar duplicados.

**Activar el scheduler:**
```sql
SET GLOBAL event_scheduler = ON;
SHOW VARIABLES LIKE 'event_scheduler';
```



----

## Guía de pruebas paso a paso

### Paso 1 — Crear la base de datos y las tablas

```sql
SOURCE tablas.sql;
SHOW TABLES;
-- Resultado esperado: 18 tablas
```

### Paso 2 — Aplicar particionamiento

```sql
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS pagos;
DROP TABLE IF EXISTS logs_movimientos;
DROP TABLE IF EXISTS reporte_pagos_pendientes;
DROP TABLE IF EXISTS facturas;

SET FOREIGN_KEY_CHECKS = 1;

SOURCE particiones.sql;


### Paso 3 — Cargar datos de prueba

```sql
SOURCE inserts.sql;

SELECT COUNT(*) FROM personas;        -- Esperado: 6
SELECT COUNT(*) FROM inmuebles;       -- Esperado: 3
SELECT COUNT(*) FROM contratos;       -- Esperado: 3
SELECT COUNT(*) FROM pagos;           -- Esperado: 3
```

### Paso 4 — Cargar funciones y verificar

```sql
SOURCE funciones.sql;

-- Verificar función 1: comisión de venta
SELECT calcular_comision_venta('CT002');
-- Esperado: 7500000.00 (250,000,000 × 3%)

-- Verificar función 2: deuda de arriendo
SELECT deuda_contrato_arriendo('CT001');
-- CT001 tiene valor_total=14,400,000 y 1 pago pagado de 1,200,000
-- Esperado: 13200000.00

-- Verificar función 3: inmuebles disponibles
SELECT total_inmuebles_disponibles('Casa');
-- Esperado: 1 (I001 está disponible, I002 está arrendado)
```

### Paso 5 — Cargar triggers y probar encadenamiento

```sql
SOURCE triggers.sql;

-- Probar trigger de cambio de estado + encadenamiento
UPDATE inmuebles SET estado_inmueble_id = 'EI03' WHERE inmueble_id = 'I001';
SELECT * FROM logs_movimientos WHERE nombre_del_movimiento = 'CAMBIO_ESTADO_INMUEBLE';
-- Debe mostrar: "Inmueble I001 cambio de "Disponible" a "Vendido""

-- Restaurar para las siguientes pruebas
UPDATE inmuebles SET estado_inmueble_id = 'EI01' WHERE inmueble_id = 'I001';

-- Probar trigger de validación de precio
INSERT INTO inmuebles VALUES ('I999','Sin precio','TI01','EI01','Calle X','CI01',50,NULL,NULL,NULL,NULL,'A001',CURDATE());
-- Esperado: Error "El inmueble debe tener al menos precio de venta o precio de arriendo."

-- Probar trigger de nuevo contrato (encadena con cambio de estado)
INSERT INTO contratos VALUES ('CT004','TC02',1,'2025-06-01','2026-05-31',12000000,'C004','I001','A001');
SELECT estado_inmueble_id FROM inmuebles WHERE inmueble_id = 'I001';
-- Esperado: EI02 (Arrendado) — el trigger lo cambió automáticamente
SELECT * FROM logs_movimientos ORDER BY fecha_hora DESC LIMIT 3;
-- Debe mostrar NUEVO_CONTRATO y CAMBIO_ESTADO_INMUEBLE
```

### Paso 6 — Cargar procedimientos y probar

```sql
SOURCE procedimientos.sql;

-- Probar registrar_pago exitoso
CALL registrar_pago('PG010', 'CT001', '2025-05-05', 1200000, 'TP01', 'EP01');
-- Esperado: "Pago PG010 registrado correctamente."
SELECT * FROM logs_movimientos WHERE nombre_del_movimiento = 'REGISTRO_PAGO';

-- Probar registrar_pago con contrato inexistente (debe ir a error_logs)
CALL registrar_pago('PG011', 'CT999', '2025-05-05', 1200000, 'TP01', 'EP01');
-- Esperado: "Error: el contrato CT999 no existe."
SELECT * FROM error_logs ORDER BY fecha_hora DESC LIMIT 1;

-- Probar registrar_pago con monto negativo
CALL registrar_pago('PG012', 'CT001', '2025-05-05', -500, 'TP01', 'EP01');
-- Esperado: "Error: el monto del pago debe ser mayor a cero."

-- Probar obtener_deuda_cliente
CALL obtener_deuda_cliente('C001');

-- Esperado: tabla con CT001, deuda calculada

-- Probar finalizar_contrato
CALL finalizar_contrato('CT001', 2);
SELECT estado_contrato_id FROM contratos WHERE contrato_id = 'CT001';
-- Esperado: 2 (Finalizado)
SELECT estado_inmueble_id FROM inmuebles WHERE inmueble_id = 'I002';
-- Esperado: EI01 (Disponible) — el trigger lo devolvió

-- Probar que no se puede reactivar
UPDATE contratos SET estado_contrato_id = 1 WHERE contrato_id = 'CT001';
-- Esperado: Error "No se puede reactivar un contrato finalizado o cancelado."
```

### Paso 7 — Cargar índices

```sql
SOURCE indices.sql;
SHOW INDEX FROM contratos;
SHOW INDEX FROM pagos;
SHOW INDEX FROM inmuebles;
```

### Paso 8 — Crear vistas

```sql
SOURCE vistas.sql;

SELECT * FROM v_inmuebles_disponibles;
SELECT * FROM v_contratos_activos;
SELECT * FROM v_pagos_pendientes_y_vencidos;

SHOW FULL TABLES WHERE Table_type = 'VIEW';
```


### Paso 9 — Crear usuarios y verificar

```sql
SOURCE creacionUsuarios.sql;

SHOW GRANTS FOR 'agente_user'@'localhost';
SHOW GRANTS FOR 'contador_user'@'localhost';
SHOW GRANTS FOR 'cliente_user'@'localhost';
```

### Paso 10 — Activar y verificar eventos

```sql
SET GLOBAL event_scheduler = ON;
SOURCE evento.sql;
SHOW EVENTS;

-- Simular ejecución manual del evento de reporte
INSERT INTO reporte_pagos_pendientes (fecha_reporte, contrato_id, cliente_id, inmueble_id, tipo_contrato, monto_pendiente, cantidad_pagos)
SELECT CURDATE(), c.contrato_id, c.cliente_id, c.inmueble_id, tc.nombre_tipo_contrato,
       deuda_contrato_arriendo(c.contrato_id), COUNT(p.pago_id)
FROM contratos c
JOIN tipos_contratos tc ON c.tipo_contrato_id = tc.tipo_contrato_id
LEFT JOIN pagos p ON p.contrato_id = c.contrato_id AND p.estado_pago_id = 'EP02'
WHERE tc.nombre_tipo_contrato = 'Arriendo'
  AND c.estado_contrato_id = 1
  AND deuda_contrato_arriendo(c.contrato_id) > 0
GROUP BY c.contrato_id, c.cliente_id, c.inmueble_id, tc.nombre_tipo_contrato;

SELECT * FROM reporte_pagos_pendientes;
```

### Verificación final — revisión de logs

```sql
-- Ver todos los movimientos registrados
SELECT * FROM logs_movimientos ORDER BY fecha_hora DESC;
```

![alt text](imagenes/logs_movimientos.png)

```

-- Ver todos los errores registrados
SELECT * FROM error_logs ORDER BY fecha_hora DESC;
```
![alt text](imagenes/error_logs.png)

### Tecnologias utilizadas:

- MySQL
- SQL (Procedimientos Almacenados, Funciones, Triggers, Eventos, Vistas)
- Modelo Relacional — Normalización hasta 3FN