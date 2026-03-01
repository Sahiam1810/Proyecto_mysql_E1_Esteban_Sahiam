USE inmobiliaria;

-- PERSONAS

INSERT INTO personas VALUES
('P001','Carlos','Ramirez','1010','3001111111','carlos@email.com','Calle 10 #5-20','1985-05-10'),
('P002','Laura','Gomez','2020','3002222222','laura@email.com','Carrera 12 #8-15','1990-07-22'),
('P003','Andres','Martinez','3030','3003333333','andres@email.com','Av 5 #20-10','1982-03-14'),
('P004','Sofia','Torres','4040','3004444444','sofia@email.com','Calle 8 #3-40','1995-11-02'),
('P005','Jorge','Castro','5050','3005555555','jorge@email.com','Carrera 15 #9-33','1978-09-18'),
('P006','Ana','Jaimez','6060','3006666666','ana@email.com','Carrera 19 #8-33','1979-10-18');


-- CLIENTES

INSERT INTO clientes VALUES
('C001','P002'),
('C002','P004'),
('C003','P005'),
('C004','P006');


-- AGENTES

INSERT INTO agentes VALUES
('A001','P001',3.00),
('A002','P003',2.50);


-- TIPOS INMUEBLES

INSERT INTO tipos_inmuebles VALUES
('TI01','Casa'),
('TI02','Apartamento'),
('TI03','Local');


-- ESTADOS INMUEBLES

INSERT INTO estados_inmuebles VALUES
('EI01','Disponible'),
('EI02','Arrendado'),
('EI03','Vendido');


-- CIUDADES

INSERT INTO ciudades VALUES
('CI01','Cucuta'),
('CI02','Villa del Rosario'),
('CI03','Los Patios');


-- INMUEBLES

INSERT INTO inmuebles VALUES
('I001','Casa amplia con patio','TI01','EI01','Calle 5 #10-20','CI01',120,3,2,250000000,NULL,'A001',CURDATE()),
('I002','Apartamento moderno','TI02','EI02','Carrera 12 #6-30','CI01',80,2,2,NULL,1200000,'A002',CURDATE()),
('I003','Local comercial centro','TI03','EI01','Av 0 #8-15','CI01',60,NULL,1,180000000,1500000,'A001',CURDATE());


-- TIPOS CONTRATOS

INSERT INTO tipos_contratos VALUES
('TC01','Venta'),
('TC02','Arriendo');

-- ESTADOS CONTRATOS

INSERT INTO estados_contratos VALUES
(1,'Activo'),
(2,'Finalizado'),
(3,'Cancelado'),
(4,'Suspendido');


-- CONTRATOS

INSERT INTO contratos VALUES
('CT001','TC02',1,'2025-01-01','2025-12-31',14400000,'C001','I002','A002'),
('CT002','TC01',1,'2025-02-15',NULL,250000000,'C002','I001','A001'),
('CT003','TC02',1,'2025-03-01','2026-02-28',12000000,'C003','I003','A001');

-- TIPOS PAGOS

INSERT INTO tipos_pagos VALUES
('TP01','Efectivo'),
('TP02','Transferencia'),
('TP03','Consignacion');


-- ESTADOS PAGOS

INSERT INTO estados_pagos VALUES
('EP01','Pagado'),
('EP02','Pendiente'),
('EP03','Vencido');


-- PAGOS

INSERT INTO pagos VALUES
('PG001','CT001','2025-01-05',1200000,'TP02','EP01'),
('PG002','CT001','2025-02-05',1200000,'TP02','EP02'),
('PG003','CT001','2025-03-05',1200000,'TP02','EP03');



-- ESTADOS FACTURACION

INSERT INTO estados_facturacion VALUES
('EF01','Emitida'),
('EF02','Pagada'),
('EF03','Anulada');


-- FACTURAS

INSERT INTO facturas VALUES
('F001','CT001',CURDATE(), DATE_ADD(CURDATE(), INTERVAL 15 DAY), 1200000,'EF02'),
('F002','CT002',CURDATE(), DATE_ADD(CURDATE(), INTERVAL 15 DAY), 1200000,'EF01');