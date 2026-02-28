-- INDICE cliente_id

CREATE INDEX idx_contratos_cliente 
ON contratos(cliente_id);

-- INDICE inmueble_id
CREATE INDEX idx_contratos_inmueble 
ON contratos(inmueble_id);

--Indice agente_id
CREATE INDEX idx_contratos_agente 
ON contratos(agente_id);

--Indice estado_contrato_id
CREATE INDEX idx_contratos_estado 
ON contratos(estado_contrato_id);

-- Indice tipo_contrato_id
CREATE INDEX idx_contratos_tipo 
ON contratos(tipo_contrato_id);

-- Indice contrato id
CREATE INDEX idx_pagos_contrato 
ON pagos(contrato_id);

-- Indice estado pago id
CREATE INDEX idx_pagos_estado 
ON pagos(estado_pago_id);

-- Indice fecha_pago
CREATE INDEX idx_pagos_fecha 
ON pagos(fecha_pago);

-- indice compuesto
CREATE INDEX idx_pagos_contrato_estado 
ON pagos(contrato_id, estado_pago_id);

-- Indexar estado_inmueble_id
CREATE INDEX idx_inmuebles_estado 
ON inmuebles(estado_inmueble_id);

-- indexar tipo_inmueble_id
CREATE INDEX idx_inmuebles_tipo 
ON inmuebles(tipo_inmueble_id);

-- indice ciudad_id
CREATE INDEX idx_inmuebles_ciudad 
ON inmuebles(ciudad_id);

-- conpuesto, estado y tipo inmueble
CREATE INDEX idx_inmuebles_estado_tipo
ON inmuebles(estado_inmueble_id, tipo_inmueble_id);

-- contrato_id
CREATE INDEX idx_facturas_contrato 
ON facturas(contrato_id);

-- estado_factura_id
CREATE INDEX idx_facturas_estado 
ON facturas(estado_factura_id);