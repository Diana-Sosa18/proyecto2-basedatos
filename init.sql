-- ============================================================
-- TIENDA DB - Script de inicialización completo
-- Base de datos: tiendadb
-- ============================================================

CREATE TABLE IF NOT EXISTS categorias (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT
);

CREATE TABLE IF NOT EXISTS proveedores (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    contacto VARCHAR(100),
    telefono VARCHAR(20),
    email VARCHAR(100),
    direccion TEXT
);

CREATE TABLE IF NOT EXISTS productos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    precio NUMERIC(10,2) NOT NULL CHECK (precio >= 0),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
    stock_minimo INTEGER NOT NULL DEFAULT 5,
    categoria_id INTEGER NOT NULL REFERENCES categorias(id),
    proveedor_id INTEGER NOT NULL REFERENCES proveedores(id),
    creado_en TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS empleados (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    telefono VARCHAR(20),
    cargo VARCHAR(80),
    activo BOOLEAN DEFAULT TRUE,
    creado_en TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS usuarios (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    rol VARCHAR(20) NOT NULL DEFAULT 'empleado' CHECK (rol IN ('admin','empleado')),
    empleado_id INTEGER REFERENCES empleados(id),
    creado_en TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    telefono VARCHAR(20),
    direccion TEXT,
    creado_en TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ventas (
    id SERIAL PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(id),
    empleado_id INTEGER NOT NULL REFERENCES empleados(id),
    fecha TIMESTAMP DEFAULT NOW(),
    total NUMERIC(10,2) NOT NULL DEFAULT 0,
    estado VARCHAR(20) NOT NULL DEFAULT 'completada' CHECK (estado IN ('completada','cancelada','pendiente')),
    notas TEXT
);

CREATE TABLE IF NOT EXISTS detalle_ventas (
    id SERIAL PRIMARY KEY,
    venta_id INTEGER NOT NULL REFERENCES ventas(id) ON DELETE CASCADE,
    producto_id INTEGER NOT NULL REFERENCES productos(id),
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL,
    subtotal NUMERIC(10,2) GENERATED ALWAYS AS (cantidad * precio_unitario) STORED
);

CREATE INDEX IF NOT EXISTS idx_productos_categoria ON productos(categoria_id);
CREATE INDEX IF NOT EXISTS idx_productos_proveedor ON productos(proveedor_id);
CREATE INDEX IF NOT EXISTS idx_ventas_cliente ON ventas(cliente_id);
CREATE INDEX IF NOT EXISTS idx_ventas_empleado ON ventas(empleado_id);
CREATE INDEX IF NOT EXISTS idx_ventas_fecha ON ventas(fecha);
CREATE INDEX IF NOT EXISTS idx_detalle_venta ON detalle_ventas(venta_id);

CREATE OR REPLACE VIEW vista_ventas_detalle AS
SELECT
    v.id AS venta_id,
    v.fecha,
    v.total,
    v.estado,
    c.nombre || ' ' || c.apellido AS cliente,
    c.email AS cliente_email,
    e.nombre || ' ' || e.apellido AS empleado,
    e.cargo AS empleado_cargo,
    COUNT(dv.id) AS cantidad_items
FROM ventas v
JOIN clientes c ON v.cliente_id = c.id
JOIN empleados e ON v.empleado_id = e.id
LEFT JOIN detalle_ventas dv ON dv.venta_id = v.id
GROUP BY v.id, v.fecha, v.total, v.estado, c.nombre, c.apellido, c.email, e.nombre, e.apellido, e.cargo;

CREATE OR REPLACE VIEW vista_productos_completo AS
SELECT
    p.id,
    p.nombre,
    p.descripcion,
    p.precio,
    p.stock,
    p.stock_minimo,
    CASE WHEN p.stock <= p.stock_minimo THEN true ELSE false END AS stock_bajo,
    cat.nombre AS categoria,
    prov.nombre AS proveedor
FROM productos p
JOIN categorias cat ON p.categoria_id = cat.id
JOIN proveedores prov ON p.proveedor_id = prov.id;

CREATE OR REPLACE VIEW vista_reporte_productos AS
SELECT
    p.id,
    p.nombre AS producto,
    cat.nombre AS categoria,
    SUM(dv.cantidad) AS total_vendido,
    SUM(dv.subtotal) AS ingresos_totales,
    COUNT(DISTINCT dv.venta_id) AS num_ventas
FROM detalle_ventas dv
JOIN productos p ON dv.producto_id = p.id
JOIN categorias cat ON p.categoria_id = cat.id
JOIN ventas v ON dv.venta_id = v.id
WHERE v.estado = 'completada'
GROUP BY p.id, p.nombre, cat.nombre;

INSERT INTO categorias (nombre, descripcion) VALUES
('Electrónica', 'Dispositivos y gadgets electrónicos'),
('Ropa', 'Prendas de vestir para todas las edades'),
('Alimentos', 'Productos alimenticios y bebidas'),
('Hogar', 'Artículos para el hogar y decoración'),
('Deportes', 'Equipos y accesorios deportivos'),
('Libros', 'Libros, revistas y material educativo'),
('Juguetes', 'Juguetes y juegos para niños'),
('Herramientas', 'Herramientas y ferretería'),
('Belleza', 'Cosméticos y cuidado personal'),
('Automóvil', 'Accesorios y repuestos para vehículos');

INSERT INTO proveedores (nombre, contacto, telefono, email, direccion) VALUES
('TechSupply S.A.', 'Carlos Mendoza', '2222-1111', 'carlos@techsupply.com', 'Zona 10, Guatemala'),
('ModaGT', 'Ana López', '2233-4455', 'ana@modagt.com', 'Zona 1, Guatemala'),
('Alimentos Del Campo', 'Pedro Ramírez', '2244-5566', 'pedro@delcampo.com', 'Zona 5, Guatemala'),
('HogarPlus', 'María García', '2255-6677', 'maria@hogarplus.com', 'Zona 4, Guatemala'),
('SportZone', 'Juan Ortiz', '2266-7788', 'juan@sportzone.com', 'Zona 11, Guatemala'),
('Editorial Educativa', 'Rosa Flores', '2277-8899', 'rosa@editorial.com', 'Zona 9, Guatemala'),
('JuguetolandiA', 'Luis Morales', '2288-9900', 'luis@juguetol.com', 'Zona 7, Guatemala'),
('FerreTotal', 'Carmen Ruiz', '2299-0011', 'carmen@ferretotal.com', 'Zona 6, Guatemala'),
('BellezaHoy', 'Patricia Vásquez', '2211-2233', 'pati@bellezahoy.com', 'Zona 13, Guatemala'),
('AutoPartes GT', 'Roberto Díaz', '2200-1122', 'roberto@autopartes.com', 'Zona 12, Guatemala');

INSERT INTO productos (nombre, descripcion, precio, stock, stock_minimo, categoria_id, proveedor_id) VALUES
('Laptop HP 15"', 'Laptop Intel Core i5, 8GB RAM, 256GB SSD', 4500.00, 15, 3, 1, 1),
('Mouse Inalámbrico', 'Mouse ergonómico sin cable, 1600 DPI', 150.00, 40, 5, 1, 1),
('Teclado Mecánico', 'Teclado retroiluminado RGB switches azules', 350.00, 25, 5, 1, 1),
('Monitor 24"', 'Monitor Full HD IPS 75Hz', 1800.00, 10, 2, 1, 1),
('Camisa Formal Hombre', 'Camisa manga larga 100% algodón', 180.00, 50, 10, 2, 2),
('Jeans Slim Mujer', 'Jeans elasticados corte slim fit', 220.00, 45, 10, 2, 2),
('Vestido Casual', 'Vestido floral talla S-XL', 195.00, 30, 8, 2, 2),
('Aceite de Oliva 1L', 'Aceite de oliva extra virgen importado', 85.00, 60, 15, 3, 3),
('Café Molido 500g', 'Café guatemalteco de altura', 65.00, 80, 20, 3, 3),
('Arroz Integral 2Kg', 'Arroz integral orgánico', 35.00, 100, 25, 3, 3),
('Lámpara LED', 'Lámpara de escritorio LED regulable', 280.00, 20, 5, 4, 4),
('Juego de Sábanas', 'Sábanas 100% algodón Queen size', 320.00, 18, 4, 4, 4),
('Cojines Decorativos x2', 'Set de 2 cojines decorativos', 120.00, 35, 8, 4, 4),
('Bicicleta Montaña', 'Bicicleta 21 velocidades rin 26"', 2800.00, 8, 2, 5, 5),
('Pelota de Fútbol', 'Pelota oficial reglamentaria', 150.00, 40, 10, 5, 5),
('Guantes de Box', 'Guantes de entrenamiento 12oz', 250.00, 22, 5, 5, 5),
('Python Para Todos', 'Libro introducción a la programación', 120.00, 30, 5, 6, 6),
('Matemáticas Avanzadas', 'Libro cálculo diferencial e integral', 145.00, 25, 5, 6, 6),
('Set de Legos 500pz', 'Set construcción 500 piezas', 340.00, 20, 5, 7, 7),
('Muñeca Articulada', 'Muñeca con accesorios incluidos', 180.00, 28, 6, 7, 7),
('Taladro Eléctrico', 'Taladro 500W con accesorios', 650.00, 12, 3, 8, 8),
('Set de Destornilladores', 'Set 20 piezas acero inoxidable', 120.00, 30, 8, 8, 8),
('Shampoo Profesional', 'Shampoo reparador 400ml', 75.00, 55, 15, 9, 9),
('Perfume Floral 100ml', 'Eau de parfum notas florales', 380.00, 20, 5, 9, 9),
('Funda para Asiento', 'Funda universal para asiento de auto', 195.00, 18, 4, 10, 10),
('Cargador USB Carro', 'Cargador doble USB para vehículo', 85.00, 45, 10, 10, 10);

INSERT INTO empleados (nombre, apellido, email, telefono, cargo) VALUES
('Andrea', 'Martínez', 'andrea@tienda.com', '5511-2233', 'Administrador'),
('Carlos', 'López', 'carlos@tienda.com', '5522-3344', 'Vendedor'),
('María', 'García', 'maria@tienda.com', '5533-4455', 'Vendedor'),
('José', 'Rodríguez', 'jose@tienda.com', '5544-5566', 'Cajero'),
('Lucía', 'Hernández', 'lucia@tienda.com', '5555-6677', 'Vendedor'),
('Diego', 'Morales', 'diego@tienda.com', '5566-7788', 'Bodeguero'),
('Sofía', 'Jiménez', 'sofia@tienda.com', '5577-8899', 'Vendedor'),
('Pablo', 'Pérez', 'pablo@tienda.com', '5588-9900', 'Cajero'),
('Valeria', 'Torres', 'valeria@tienda.com', '5599-0011', 'Vendedor'),
('Fernando', 'Ramírez', 'fernando@tienda.com', '5500-1122', 'Supervisor');

INSERT INTO usuarios (username, password_hash, rol, empleado_id) VALUES
('admin', '$2b$10$rOzGBOyqJ3Fk5cF8v8Wm8.zK9xH2P1N7mL4sT6uY0wE3dA5qR1vC', 'admin', 1),
('vendedor1', '$2b$10$rOzGBOyqJ3Fk5cF8v8Wm8.zK9xH2P1N7mL4sT6uY0wE3dA5qR1vC', 'empleado', 2),
('vendedor2', '$2b$10$rOzGBOyqJ3Fk5cF8v8Wm8.zK9xH2P1N7mL4sT6uY0wE3dA5qR1vC', 'empleado', 3);

INSERT INTO clientes (nombre, apellido, email, telefono, direccion) VALUES
('Roberto', 'Gómez', 'roberto@gmail.com', '5001-1001', 'Zona 1, Guatemala'),
('Isabella', 'Castro', 'isabella@gmail.com', '5002-2002', 'Zona 10, Guatemala'),
('Andrés', 'Vargas', 'andres@gmail.com', '5003-3003', 'Zona 5, Guatemala'),
('Camila', 'Mendoza', 'camila@gmail.com', '5004-4004', 'Zona 11, Guatemala'),
('Sebastián', 'Reyes', 'sebastian@gmail.com', '5005-5005', 'Zona 7, Guatemala'),
('Valentina', 'Cruz', 'valentina@gmail.com', '5006-6006', 'Zona 4, Guatemala'),
('Mateo', 'Flores', 'mateo@gmail.com', '5007-7007', 'Zona 9, Guatemala'),
('Gabriela', 'Rivera', 'gabriela@gmail.com', '5008-8008', 'Zona 6, Guatemala'),
('Daniel', 'Ortega', 'daniel@gmail.com', '5009-9009', 'Zona 13, Guatemala'),
('Mariana', 'Ruiz', 'mariana@gmail.com', '5010-0010', 'Zona 12, Guatemala'),
('Emilio', 'Díaz', 'emilio@gmail.com', '5011-1011', 'Zona 3, Guatemala'),
('Natalia', 'Herrera', 'natalia@gmail.com', '5012-2012', 'Zona 2, Guatemala'),
('Alejandro', 'Moreno', 'alejandro@gmail.com', '5013-3013', 'Zona 8, Guatemala'),
('Daniela', 'Guerrero', 'daniela@gmail.com', '5014-4014', 'Zona 15, Guatemala'),
('Santiago', 'Delgado', 'santiago@gmail.com', '5015-5015', 'Zona 16, Guatemala'),
('Laura', 'Aguilar', 'laura@gmail.com', '5016-6016', 'Zona 17, Guatemala'),
('Juan', 'Cervantes', 'juan@gmail.com', '5017-7017', 'Zona 18, Guatemala'),
('Paula', 'Ríos', 'paula@gmail.com', '5018-8018', 'Zona 19, Guatemala'),
('Miguel', 'Sandoval', 'miguel@gmail.com', '5019-9019', 'Zona 21, Guatemala'),
('Carolina', 'Vega', 'carolina@gmail.com', '5020-0020', 'Mixco, Guatemala'),
('Ricardo', 'Soto', 'ricardo@gmail.com', '5021-1021', 'Villa Nueva, Guatemala'),
('Elena', 'Miranda', 'elena@gmail.com', '5022-2022', 'San Miguel Petapa'),
('Francisco', 'León', 'francisco@gmail.com', '5023-3023', 'Amatitlán, Guatemala'),
('Adriana', 'Fuentes', 'adriana@gmail.com', '5024-4024', 'Antigua Guatemala'),
('Javier', 'Campos', 'javier@gmail.com', '5025-5025', 'Escuintla, Guatemala');

INSERT INTO ventas (cliente_id, empleado_id, fecha, total, estado) VALUES
(1, 2, NOW() - INTERVAL '30 days', 4650.00, 'completada'),
(2, 3, NOW() - INTERVAL '29 days', 370.00, 'completada'),
(3, 2, NOW() - INTERVAL '28 days', 2950.00, 'completada'),
(4, 5, NOW() - INTERVAL '27 days', 530.00, 'completada'),
(5, 3, NOW() - INTERVAL '26 days', 1800.00, 'completada'),
(6, 2, NOW() - INTERVAL '25 days', 415.00, 'completada'),
(7, 7, NOW() - INTERVAL '24 days', 650.00, 'completada'),
(8, 5, NOW() - INTERVAL '23 days', 340.00, 'completada'),
(9, 3, NOW() - INTERVAL '22 days', 185.00, 'completada'),
(10, 2, NOW() - INTERVAL '21 days', 4500.00, 'completada'),
(11, 7, NOW() - INTERVAL '20 days', 700.00, 'completada'),
(12, 5, NOW() - INTERVAL '19 days', 280.00, 'completada'),
(13, 2, NOW() - INTERVAL '18 days', 520.00, 'completada'),
(14, 3, NOW() - INTERVAL '17 days', 1200.00, 'completada'),
(15, 7, NOW() - INTERVAL '16 days', 850.00, 'completada'),
(16, 5, NOW() - INTERVAL '15 days', 430.00, 'completada'),
(17, 2, NOW() - INTERVAL '14 days', 960.00, 'completada'),
(18, 3, NOW() - INTERVAL '13 days', 375.00, 'completada'),
(19, 7, NOW() - INTERVAL '12 days', 2800.00, 'completada'),
(20, 5, NOW() - INTERVAL '11 days', 760.00, 'completada'),
(21, 2, NOW() - INTERVAL '10 days', 195.00, 'completada'),
(22, 3, NOW() - INTERVAL '9 days', 650.00, 'completada'),
(23, 7, NOW() - INTERVAL '8 days', 320.00, 'completada'),
(24, 5, NOW() - INTERVAL '7 days', 4650.00, 'completada'),
(25, 2, NOW() - INTERVAL '6 days', 500.00, 'completada'),
(1, 3, NOW() - INTERVAL '5 days', 150.00, 'completada'),
(2, 7, NOW() - INTERVAL '4 days', 340.00, 'cancelada'),
(3, 5, NOW() - INTERVAL '3 days', 1950.00, 'completada'),
(4, 2, NOW() - INTERVAL '2 days', 875.00, 'completada'),
(5, 3, NOW() - INTERVAL '1 day', 420.00, 'pendiente');

INSERT INTO detalle_ventas (venta_id, producto_id, cantidad, precio_unitario) VALUES
(1, 1, 1, 4500.00),(1, 2, 1, 150.00),
(2, 5, 1, 180.00),(2, 6, 1, 220.00),
(3, 14, 1, 2800.00),(3, 15, 1, 150.00),
(4, 8, 2, 85.00),(4, 9, 3, 65.00),(4, 10, 5, 35.00),
(5, 4, 1, 1800.00),
(6, 11, 1, 280.00),(6, 23, 1, 75.00),(6, 9, 1, 65.00),
(7, 21, 1, 650.00),
(8, 19, 1, 340.00),
(9, 16, 1, 150.00),(9, 10, 1, 35.00),
(10, 1, 1, 4500.00),
(11, 3, 2, 350.00),
(12, 11, 1, 280.00),
(13, 5, 1, 180.00),(13, 7, 1, 195.00),(13, 23, 1, 75.00),(13, 9, 1, 65.00),
(14, 17, 2, 120.00),(14, 18, 2, 145.00),(14, 9, 5, 65.00),
(15, 16, 2, 250.00),(15, 15, 1, 150.00),(15, 10, 5, 35.00),
(16, 22, 1, 120.00),(16, 8, 2, 85.00),(16, 23, 1, 75.00),(16, 9, 2, 65.00),
(17, 2, 2, 150.00),(17, 3, 1, 350.00),(17, 22, 1, 120.00),(17, 9, 3, 65.00),
(18, 5, 1, 180.00),(18, 23, 1, 75.00),(18, 10, 2, 35.00),(18, 9, 1, 65.00),
(19, 14, 1, 2800.00),
(20, 16, 2, 250.00),(20, 9, 4, 65.00),
(21, 25, 1, 195.00),
(22, 21, 1, 650.00),
(23, 12, 1, 320.00),
(24, 1, 1, 4500.00),(24, 2, 1, 150.00),
(25, 6, 1, 220.00),(25, 7, 1, 195.00),(25, 9, 1, 65.00),
(26, 15, 1, 150.00),
(27, 12, 1, 320.00),(27, 9, 2, 65.00),
(28, 3, 1, 350.00),(28, 11, 1, 280.00),(28, 2, 1, 150.00),(28, 9, 5, 65.00),
(29, 20, 2, 180.00),(29, 16, 1, 250.00),(29, 23, 1, 75.00),(29, 9, 3, 65.00),
(30, 8, 2, 85.00),(30, 9, 2, 65.00),(30, 10, 3, 35.00),(30, 23, 1, 75.00);