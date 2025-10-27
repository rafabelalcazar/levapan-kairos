-- 1. CREAR LA TABLA DIMENSIONAL dimCentros

/*
CREATE TABLE dimCentrosLocations (
    code NVARCHAR(4) PRIMARY KEY, -- Código del centro (C001, D001, etc.)
    descr NVARCHAR(100) NOT NULL, -- Nombre completo del centro
    area_valoracion NVARCHAR(4) NOT NULL, -- Código del área de valoración
    cliente NVARCHAR(10) NULL, -- Código del cliente (permite NULL si no aplica)
    proveedor NVARCHAR(10) NULL, -- Código del proveedor (permite NULL si no aplica)
    fabkl CHAR(2) NULL, -- Código de Fábrica (CO, EC, Z1)
    ciudad NVARCHAR(50) NULL, -- Nombre de la ciudad
    org_compras CHAR(4) NULL -- Organización de Compras
);
*/

---

-- 2. INSERTAR LOS DATOS
/*
INSERT INTO dimCentrosLocations (code, descr, area_valoracion, cliente, proveedor, fabkl, ciudad, org_compras) VALUES
(N'C001', N'Cedi Rionegro', N'C001', N'1000004235', NULL, N'CO', N'RIONEGRO', N'0001'),
(N'C002', N'Cedi Funza', N'C002', N'1000004236', NULL, N'CO', N'FUNZA', N'0001'),
(N'D001', N'Distrito Bogotá', N'D001', N'1000004269', NULL, N'CO', N'BOGOTÁ', N'0001'),
(N'D002', N'Distrito Barranquilla', N'D002', N'1000004237', NULL, N'CO', N'BARRANQUILLA', N'0001'),
(N'D003', N'Distrito Medellín', N'D003', N'1000004238', NULL, N'CO', N'GIRARDOTA', N'0001'),
(N'D004', N'Distrito Cali', N'D004', N'1000004239', NULL, N'CO', N'CALI', N'0001'),
(N'D005', N'Distrito Pereira', N'D005', N'1000004240', NULL, N'CO', N'PEREIRA', N'0001'),
(N'D006', N'Distrito Bucaramanga', N'D006', N'1000004241', NULL, N'CO', N'BUCARAMANGA', N'0001'),
(N'D007', N'Distrito Tunja', N'D007', N'1000004242', NULL, N'CO', N'TUNJA', N'0001'),
(N'D008', N'Distrito Neiva', N'D008', N'1000004251', NULL, N'CO', N'NEIVA', N'0001'),
(N'D009', N'Distrito Villavicencio', N'D009', N'1000004243', NULL, N'CO', N'VILLAVICENCIO', N'0001'),
(N'D010', N'Distrito Barranquilla 2', N'D010', N'1000004244', NULL, N'CO', N'BARRANQUILLA', N'0001'),
(N'D011', N'Distrito Valledupar', N'D011', N'1000004245', NULL, N'CO', N'VALLEDUPAR', N'0001'),
(N'D012', N'Distrito Montería', N'D012', N'1000004246', NULL, N'CO', N'MONTERÍA', N'0001'),
(N'D013', N'Distrito Cartagena', N'D013', N'1000004247', NULL, N'CO', N'CARTAGENA', N'0001'),
(N'D014', N'Distrito Sincelejo', N'D014', N'1000004248', NULL, N'CO', N'SINCELEJO', N'0001'),
(N'D015', N'Distrito Tulua-Pereira', N'D015', N'1000004249', NULL, N'CO', N'TULUÁ', N'0001'),
(N'D016', N'Distrito Apartadó', N'D016', N'1000004250', NULL, N'CO', N'APARTADÓ', N'0001'),
(N'D017', N'Tulua Proyectos', N'D017', N'1000004590', NULL, N'CO', N'TULUÁ', N'0001'),
(N'E001', N'Regional Quito', N'E001', N'1000007620', NULL, N'EC', N'QUITO', N'0003'),
(N'E002', N'Regional Guayaquil', N'E002', N'1000007621', NULL, N'EC', N'GUAYAQUIL', N'0003'),
(N'E003', N'Regional Cuenca', N'E003', N'1000007622', NULL, N'EC', N'Azuay', N'0003'),
(N'E004', N'Regional Ambato', N'E004', N'1000007623', NULL, N'EC', N'AMBATO', N'0003'),
(N'E005', N'Regional Santo Domingo', N'E005', N'1000007628', NULL, N'EC', N'SANTO DOMINGO', N'0003'),
(N'E006', N'Regional Manta', N'E006', N'1000007624', NULL, N'EC', N'MANTA', N'0003'),
(N'E007', N'Regional Ibarra', N'E007', N'1000007625', NULL, N'EC', N'IBARRA', N'0003'),
(N'E008', N'Artes Gastronomicos', N'E008', N'1000007626', NULL, N'EC', N'PICHINCHA', N'0003'),
(N'F001', N'Fábrica Tuluá', N'F001', N'1000004252', NULL, N'Z1', N'TULUÁ', N'0001'),
(N'F002', N'Fábrica Levacol', N'F002', N'1000004270', N'0400000000', N'CO', N'BOGOTÁ', N'0001')
*/