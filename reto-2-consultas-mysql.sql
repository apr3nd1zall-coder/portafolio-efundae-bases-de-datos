-- eFundae Nivel 3: reto 2. Ejecutar en un esquema de pruebas vacío de MySQL 8+.
-- Datos ficticios; importes en céntimos.
CREATE TABLE categoria (id INT PRIMARY KEY, nombre VARCHAR(80) NOT NULL UNIQUE);
CREATE TABLE cliente (id INT PRIMARY KEY, nombre VARCHAR(80) NOT NULL);
CREATE TABLE producto (id INT PRIMARY KEY, categoria_id INT NOT NULL, nombre VARCHAR(80) NOT NULL,
  FOREIGN KEY (categoria_id) REFERENCES categoria(id));
CREATE TABLE pedido (id INT PRIMARY KEY, cliente_id INT NOT NULL, fecha DATE NOT NULL,
  FOREIGN KEY (cliente_id) REFERENCES cliente(id));
CREATE TABLE detalle (pedido_id INT NOT NULL, producto_id INT NOT NULL,
  cantidad INT NOT NULL CHECK (cantidad > 0), precio_centimos INT NOT NULL CHECK (precio_centimos >= 0),
  PRIMARY KEY (pedido_id, producto_id), FOREIGN KEY (pedido_id) REFERENCES pedido(id),
  FOREIGN KEY (producto_id) REFERENCES producto(id));
CREATE INDEX pedido_cliente_fecha ON pedido(cliente_id, fecha);
CREATE INDEX detalle_producto ON detalle(producto_id);
INSERT INTO categoria VALUES (1,'Material'),(2,'Ropa'),(3,'Libros');
INSERT INTO cliente VALUES (1,'Cliente A'),(2,'Cliente B'),(3,'Cliente C'),(4,'Cliente D');
INSERT INTO producto VALUES (1,1,'Esterilla'),(2,2,'Cinturón'),(3,2,'Camiseta'),(4,3,'Manual');
INSERT INTO pedido VALUES (1,1,'2026-10-12'),(2,1,'2026-11-05'),(3,2,'2026-11-11'),(4,3,'2026-12-01');
INSERT INTO detalle VALUES (1,1,2,1500),(1,2,1,800),(2,2,3,750),(2,4,1,1200),(3,3,2,1000),(4,1,1,1400),(4,4,2,1200);

-- 1. Total por categoría, incluyendo categorías sin ventas.
SELECT c.nombre, COALESCE(SUM(d.cantidad * d.precio_centimos), 0) AS total_centimos
FROM categoria c LEFT JOIN producto p ON p.categoria_id = c.id
LEFT JOIN detalle d ON d.producto_id = p.id GROUP BY c.id, c.nombre ORDER BY c.id;

-- 2. Promedio de gasto por cliente de la tienda, incluidos clientes con cero gasto.
WITH gasto_cliente AS (
  SELECT c.id, COALESCE(SUM(d.cantidad * d.precio_centimos), 0) AS total_centimos
  FROM cliente c LEFT JOIN pedido p ON p.cliente_id = c.id
  LEFT JOIN detalle d ON d.pedido_id = p.id GROUP BY c.id
)
SELECT AVG(total_centimos) AS promedio_centimos FROM gasto_cliente;

-- 3. Productos más pedidos. Las unidades vendidas se muestran aparte.
SELECT p.nombre, COUNT(DISTINCT d.pedido_id) AS pedidos, SUM(d.cantidad) AS unidades
FROM producto p JOIN detalle d ON d.producto_id = p.id
GROUP BY p.id, p.nombre ORDER BY pedidos DESC, unidades DESC, p.id;

-- 4. Clientes sin pedidos.
SELECT c.id, c.nombre FROM cliente c
WHERE NOT EXISTS (SELECT 1 FROM pedido p WHERE p.cliente_id = c.id) ORDER BY c.id;
