-- eFundae, Nivel 3, reto 1: tienda de material de la escuela.
-- Motor: SQLite 3. Crear una base vacía con:
-- sqlite3 tienda.sqlite ".read reto-1-tienda.sql"
-- Importes expresados en céntimos para conservar precisión exacta.
-- clientes 1:N pedidos; pedidos 1:N detalle_pedido;
-- productos 1:N detalle_pedido. El detalle conserva el precio de compra.

PRAGMA foreign_keys = ON;
BEGIN;

CREATE TABLE clientes (
    cliente_id INTEGER PRIMARY KEY,
    nombre TEXT NOT NULL CHECK (length(trim(nombre)) > 0),
    correo TEXT NOT NULL COLLATE NOCASE UNIQUE
);

CREATE TABLE productos (
    producto_id INTEGER PRIMARY KEY,
    referencia TEXT NOT NULL UNIQUE,
    nombre TEXT NOT NULL CHECK (length(trim(nombre)) > 0),
    descripcion TEXT,
    precio_centimos INTEGER NOT NULL CHECK (
        typeof(precio_centimos) = 'integer' AND precio_centimos >= 0
    ),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (
        typeof(stock) = 'integer' AND stock >= 0
    )
);

CREATE TABLE pedidos (
    pedido_id INTEGER PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(cliente_id),
    fecha TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado TEXT NOT NULL DEFAULT 'pendiente'
        CHECK (estado IN ('pendiente', 'confirmado', 'enviado', 'cancelado'))
);

CREATE TABLE detalle_pedido (
    pedido_id INTEGER NOT NULL REFERENCES pedidos(pedido_id) ON DELETE CASCADE,
    producto_id INTEGER NOT NULL REFERENCES productos(producto_id),
    cantidad INTEGER NOT NULL CHECK (typeof(cantidad) = 'integer' AND cantidad > 0),
    precio_unitario_centimos INTEGER NOT NULL CHECK (
        typeof(precio_unitario_centimos) = 'integer' AND precio_unitario_centimos >= 0
    ),
    PRIMARY KEY (pedido_id, producto_id)
);

CREATE INDEX pedidos_cliente_idx ON pedidos(cliente_id);
CREATE INDEX detalle_producto_idx ON detalle_pedido(producto_id);

COMMIT;
