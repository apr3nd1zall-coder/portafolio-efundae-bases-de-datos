-- Reto 3: tienda Bojo Bushido. Ejecutar en una base de pruebas vacía de SQL Server.
-- 1. Esquema relacional. Los importes se expresan en céntimos.
CREATE TABLE dbo.clientes (
    cliente_id int PRIMARY KEY,
    nombre nvarchar(100) NOT NULL,
    correo nvarchar(254) NOT NULL UNIQUE
);
CREATE TABLE dbo.productos (
    producto_id int PRIMARY KEY,
    referencia varchar(20) NOT NULL UNIQUE,
    nombre nvarchar(100) NOT NULL,
    precio_centimos int NOT NULL CHECK (precio_centimos >= 0),
    stock int NOT NULL CHECK (stock >= 0)
);
CREATE TABLE dbo.pedidos (
    pedido_id int PRIMARY KEY,
    cliente_id int NOT NULL REFERENCES dbo.clientes(cliente_id),
    fecha date NOT NULL
);
CREATE TABLE dbo.detalle_pedido (
    pedido_id int NOT NULL REFERENCES dbo.pedidos(pedido_id),
    producto_id int NOT NULL REFERENCES dbo.productos(producto_id),
    cantidad int NOT NULL CHECK (cantidad > 0),
    precio_unitario_centimos int NOT NULL CHECK (precio_unitario_centimos >= 0),
    PRIMARY KEY (pedido_id, producto_id)
);
CREATE INDEX IX_pedidos_cliente_fecha ON dbo.pedidos(cliente_id, fecha);
CREATE INDEX IX_detalle_producto ON dbo.detalle_pedido(producto_id);

-- 2. Datos ficticios.
INSERT dbo.clientes VALUES (1,N'Alumna A',N'alumna@example.org'),(2,N'Alumno B',N'alumno@example.org');
INSERT dbo.productos VALUES (1,'K01',N'Cinturón',1200,12),(2,'K02',N'Protector',4500,4),(3,'K03',N'Manual',1800,0);
INSERT dbo.pedidos VALUES (1,1,'20261203'),(2,2,'20261211'),(3,1,'20261120');
INSERT dbo.detalle_pedido VALUES (1,1,2,1200),(1,2,1,4500),(2,1,1,1200),(3,2,1,4200);

-- 3. Productos disponibles, clientes y pedidos de diciembre.
SELECT producto_id, nombre, stock FROM dbo.productos WHERE stock > 0 ORDER BY nombre;
SELECT cliente_id, nombre, correo FROM dbo.clientes ORDER BY cliente_id;
SELECT p.pedido_id, p.fecha, c.nombre,
       SUM(CAST(d.cantidad AS bigint) * d.precio_unitario_centimos) AS total_centimos
FROM dbo.pedidos AS p JOIN dbo.clientes AS c ON c.cliente_id = p.cliente_id
JOIN dbo.detalle_pedido AS d ON d.pedido_id = p.pedido_id
WHERE p.fecha >= '20261201' AND p.fecha < '20270101'
GROUP BY p.pedido_id, p.fecha, c.nombre ORDER BY p.fecha, p.pedido_id;
GO

-- 4. Función tabular T-SQL que informa de pedidos y unidades por producto.
CREATE FUNCTION dbo.resumen_producto(@producto_id int)
RETURNS TABLE
AS
RETURN (
    SELECT COUNT_BIG(*) AS numero_pedidos,
           COALESCE(SUM(CAST(cantidad AS bigint)), CONVERT(bigint, 0)) AS unidades_pedidas
    FROM dbo.detalle_pedido WHERE producto_id = @producto_id
);
GO
SELECT p.referencia, p.nombre, r.numero_pedidos, r.unidades_pedidas
FROM dbo.productos AS p CROSS APPLY dbo.resumen_producto(p.producto_id) AS r
ORDER BY r.numero_pedidos DESC, p.referencia;
-- Resultados esperados: K01 (2,3), K02 (2,2) y K03 (0,0).
