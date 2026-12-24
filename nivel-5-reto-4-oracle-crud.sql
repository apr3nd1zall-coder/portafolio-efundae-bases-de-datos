CREATE TABLE n5_clientes (
  cliente_id NUMBER(10) PRIMARY KEY,
  nombre VARCHAR2(100) NOT NULL,
  direccion VARCHAR2(200) NOT NULL,
  telefono VARCHAR2(30) NOT NULL
);
CREATE TABLE n5_pedidos (
  pedido_id NUMBER(10) PRIMARY KEY,
  cliente_id NUMBER(10) NOT NULL REFERENCES n5_clientes(cliente_id),
  fecha_pedido DATE NOT NULL,
  detalle VARCHAR2(240) NOT NULL,
  monto NUMBER(12,2) NOT NULL CHECK (monto >= 0)
);
CREATE INDEX n5_pedidos_cliente_ix ON n5_pedidos(cliente_id);
-- La aplicación es responsable de COMMIT y ROLLBACK.
CREATE OR REPLACE PACKAGE tienda_n5 AS
  PROCEDURE CrearCliente(p_id NUMBER,p_nombre VARCHAR2,p_direccion VARCHAR2,p_telefono VARCHAR2);
  PROCEDURE ObtenerCliente(p_id NUMBER,p_fila OUT n5_clientes%ROWTYPE);
  PROCEDURE ActualizarCliente(p_id NUMBER,p_nombre VARCHAR2,p_direccion VARCHAR2,p_telefono VARCHAR2);
  PROCEDURE EliminarCliente(p_id NUMBER);
  PROCEDURE CrearPedido(p_id NUMBER,p_cliente NUMBER,p_fecha DATE,p_detalle VARCHAR2,p_monto NUMBER);
  PROCEDURE ObtenerPedido(p_id NUMBER,p_fila OUT n5_pedidos%ROWTYPE);
  PROCEDURE ActualizarPedido(p_id NUMBER,p_cliente NUMBER,p_fecha DATE,p_detalle VARCHAR2,p_monto NUMBER);
  PROCEDURE EliminarPedido(p_id NUMBER);
END tienda_n5;
/
CREATE OR REPLACE PACKAGE BODY tienda_n5 AS
  PROCEDURE exigir_fila(p_filas PLS_INTEGER) IS
  BEGIN
    IF p_filas=0 THEN RAISE NO_DATA_FOUND; END IF;
  END;

  -- Alta de cliente; la PK impide duplicados.
  PROCEDURE CrearCliente(p_id NUMBER,p_nombre VARCHAR2,p_direccion VARCHAR2,p_telefono VARCHAR2) IS
  BEGIN
    INSERT INTO n5_clientes(cliente_id,nombre,direccion,telefono) VALUES(p_id,p_nombre,p_direccion,p_telefono);
  END;

  -- Devuelve los datos de un cliente o NO_DATA_FOUND.
  PROCEDURE ObtenerCliente(p_id NUMBER,p_fila OUT n5_clientes%ROWTYPE) IS
  BEGIN
    SELECT cliente_id,nombre,direccion,telefono INTO p_fila FROM n5_clientes WHERE cliente_id=p_id;
  END;

  -- Modifica los datos de un cliente existente.
  PROCEDURE ActualizarCliente(p_id NUMBER,p_nombre VARCHAR2,p_direccion VARCHAR2,p_telefono VARCHAR2) IS
  BEGIN
    UPDATE n5_clientes SET nombre=p_nombre,direccion=p_direccion,telefono=p_telefono WHERE cliente_id=p_id;
    exigir_fila(SQL%ROWCOUNT);
  END;

  -- La FK impide eliminar un cliente con pedidos.
  PROCEDURE EliminarCliente(p_id NUMBER) IS
  BEGIN
    DELETE FROM n5_clientes WHERE cliente_id=p_id;
    exigir_fila(SQL%ROWCOUNT);
  END;

  -- Alta de pedido; la FK exige un cliente válido y el CHECK un monto no negativo.
  PROCEDURE CrearPedido(p_id NUMBER,p_cliente NUMBER,p_fecha DATE,p_detalle VARCHAR2,p_monto NUMBER) IS
  BEGIN
    INSERT INTO n5_pedidos(pedido_id,cliente_id,fecha_pedido,detalle,monto) VALUES(p_id,p_cliente,p_fecha,p_detalle,p_monto);
  END;

  -- Devuelve el pedido o NO_DATA_FOUND.
  PROCEDURE ObtenerPedido(p_id NUMBER,p_fila OUT n5_pedidos%ROWTYPE) IS
  BEGIN
    SELECT pedido_id,cliente_id,fecha_pedido,detalle,monto INTO p_fila FROM n5_pedidos WHERE pedido_id=p_id;
  END;

  -- Actualiza cliente, fecha, detalle y monto del pedido.
  PROCEDURE ActualizarPedido(p_id NUMBER,p_cliente NUMBER,p_fecha DATE,p_detalle VARCHAR2,p_monto NUMBER) IS
  BEGIN
    UPDATE n5_pedidos SET cliente_id=p_cliente,fecha_pedido=p_fecha,detalle=p_detalle,monto=p_monto WHERE pedido_id=p_id;
    exigir_fila(SQL%ROWCOUNT);
  END;

  -- Borra el pedido por PK o devuelve NO_DATA_FOUND.
  PROCEDURE EliminarPedido(p_id NUMBER) IS
  BEGIN
    DELETE FROM n5_pedidos WHERE pedido_id=p_id;
    exigir_fila(SQL%ROWCOUNT);
  END;
END tienda_n5;
/
DECLARE
  c n5_clientes%ROWTYPE;
  p n5_pedidos%ROWTYPE;
  n NUMBER;
  PROCEDURE verifica(ok BOOLEAN, etiqueta VARCHAR2) IS
  BEGIN
    IF ok IS NULL OR NOT ok THEN RAISE_APPLICATION_ERROR(-20901,etiqueta); END IF;
    DBMS_OUTPUT.PUT_LINE('OK: '||etiqueta);
  END;
BEGIN
  SAVEPOINT reto_n5;
  tienda_n5.CrearCliente(901,'Cliente de prueba','Calle A','0001');
  tienda_n5.ObtenerCliente(901,c);
  verifica(c.nombre='Cliente de prueba' AND c.direccion='Calle A' AND c.telefono='0001','Crear y obtener cliente');
  tienda_n5.ActualizarCliente(901,'Cliente actualizado','Calle B','0002');
  tienda_n5.ObtenerCliente(901,c);
  verifica(c.nombre='Cliente actualizado' AND c.direccion='Calle B' AND c.telefono='0002','Actualizar cliente');
  BEGIN
    tienda_n5.CrearCliente(901,'Duplicado','Calle C','0003');
    RAISE_APPLICATION_ERROR(-20902,'PK no aplicada');
  EXCEPTION WHEN DUP_VAL_ON_INDEX THEN DBMS_OUTPUT.PUT_LINE('OK: cliente duplicado rechazado'); END;
  BEGIN
    tienda_n5.CrearPedido(991,999,DATE '2026-01-03','Huerfano',10);
    RAISE_APPLICATION_ERROR(-20903,'FK no aplicada');
  EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2291 THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('OK: pedido huerfano rechazado'); END;
  tienda_n5.CrearPedido(902,901,DATE '2026-01-05','Kimono',0);
  tienda_n5.ObtenerPedido(902,p);
  verifica(p.cliente_id=901 AND p.monto=0 AND p.detalle='Kimono' AND p.fecha_pedido=DATE '2026-01-05','Crear y obtener pedido con monto cero');
  tienda_n5.ActualizarPedido(902,901,DATE '2026-01-06','Kimono y cinturon',64.25);
  tienda_n5.ObtenerPedido(902,p);
  verifica(p.monto=64.25 AND p.fecha_pedido=DATE '2026-01-06' AND p.detalle='Kimono y cinturon','Actualizar pedido');
  BEGIN
    tienda_n5.ActualizarPedido(902,901,DATE '2026-01-06','Invalido',-1);
    RAISE_APPLICATION_ERROR(-20904,'CHECK no aplicado');
  EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2290 THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('OK: monto negativo rechazado'); END;
  BEGIN
    tienda_n5.EliminarCliente(901);
    RAISE_APPLICATION_ERROR(-20905,'FK no aplicada al borrar');
  EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2292 THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('OK: cliente con pedidos protegido'); END;
  tienda_n5.EliminarPedido(902);
  BEGIN
    tienda_n5.ObtenerPedido(902,p);
    RAISE_APPLICATION_ERROR(-20906,'Pedido no eliminado');
  EXCEPTION WHEN NO_DATA_FOUND THEN DBMS_OUTPUT.PUT_LINE('OK: eliminar pedido y verificar ausencia'); END;
  tienda_n5.EliminarCliente(901);
  BEGIN
    tienda_n5.ObtenerCliente(901,c);
    RAISE_APPLICATION_ERROR(-20907,'Cliente no eliminado');
  EXCEPTION WHEN NO_DATA_FOUND THEN DBMS_OUTPUT.PUT_LINE('OK: eliminar cliente y verificar ausencia'); END;
  ROLLBACK TO reto_n5;
  SELECT COUNT(*) INTO n FROM n5_clientes;
  verifica(n=0,'Pruebas revertidas');
EXCEPTION WHEN OTHERS THEN ROLLBACK TO reto_n5; RAISE;
END;
/
