-- Nivel 3, reto 4. Ejecutar como script en un esquema de pruebas Oracle.
-- Crea dos tablas relacionadas y una API de operaciones CRUD en PL/SQL.
CREATE TABLE categorias (
  id NUMBER(10) PRIMARY KEY,
  nombre VARCHAR2(100) NOT NULL UNIQUE
);
CREATE TABLE productos (
  id NUMBER(10) PRIMARY KEY,
  categoria_id NUMBER(10) NOT NULL REFERENCES categorias(id),
  nombre VARCHAR2(100) NOT NULL,
  stock NUMBER(10) NOT NULL CHECK (stock >= 0)
);
CREATE INDEX productos_categoria_idx ON productos(categoria_id);

CREATE OR REPLACE PACKAGE tienda_crud AS
  PROCEDURE crear_categoria(p_id NUMBER, p_nombre VARCHAR2);
  PROCEDURE leer_categoria(p_id NUMBER, p_nombre OUT VARCHAR2);
  PROCEDURE actualizar_categoria(p_id NUMBER, p_nombre VARCHAR2);
  PROCEDURE borrar_categoria(p_id NUMBER);
  PROCEDURE crear_producto(p_id NUMBER, p_categoria NUMBER, p_nombre VARCHAR2, p_stock NUMBER);
  PROCEDURE leer_producto(p_id NUMBER, p_categoria OUT NUMBER, p_nombre OUT VARCHAR2, p_stock OUT NUMBER);
  PROCEDURE actualizar_producto(p_id NUMBER, p_categoria NUMBER, p_nombre VARCHAR2, p_stock NUMBER);
  PROCEDURE borrar_producto(p_id NUMBER);
END tienda_crud;
/
CREATE OR REPLACE PACKAGE BODY tienda_crud AS
  -- La transacción pertenece al llamador. Las restricciones garantizan integridad.
  PROCEDURE comprobar_fila(p_filas PLS_INTEGER) IS
  BEGIN
    IF p_filas = 0 THEN RAISE_APPLICATION_ERROR(-20001, 'Registro inexistente'); END IF;
  END;
  PROCEDURE crear_categoria(p_id NUMBER, p_nombre VARCHAR2) IS
  BEGIN INSERT INTO categorias VALUES (p_id, p_nombre); END;
  PROCEDURE leer_categoria(p_id NUMBER, p_nombre OUT VARCHAR2) IS
  BEGIN SELECT nombre INTO p_nombre FROM categorias WHERE id = p_id; END;
  PROCEDURE actualizar_categoria(p_id NUMBER, p_nombre VARCHAR2) IS
  BEGIN UPDATE categorias SET nombre = p_nombre WHERE id = p_id;
    comprobar_fila(SQL%ROWCOUNT); END;
  PROCEDURE borrar_categoria(p_id NUMBER) IS
  BEGIN DELETE FROM categorias WHERE id = p_id; comprobar_fila(SQL%ROWCOUNT); END;
  PROCEDURE crear_producto(p_id NUMBER, p_categoria NUMBER, p_nombre VARCHAR2, p_stock NUMBER) IS
  BEGIN INSERT INTO productos VALUES (p_id, p_categoria, p_nombre, p_stock); END;
  PROCEDURE leer_producto(p_id NUMBER, p_categoria OUT NUMBER, p_nombre OUT VARCHAR2, p_stock OUT NUMBER) IS
  BEGIN SELECT categoria_id, nombre, stock INTO p_categoria, p_nombre, p_stock
    FROM productos WHERE id = p_id; END;
  PROCEDURE actualizar_producto(p_id NUMBER, p_categoria NUMBER, p_nombre VARCHAR2, p_stock NUMBER) IS
  BEGIN UPDATE productos SET categoria_id = p_categoria, nombre = p_nombre, stock = p_stock WHERE id = p_id;
    comprobar_fila(SQL%ROWCOUNT); END;
  PROCEDURE borrar_producto(p_id NUMBER) IS
  BEGIN DELETE FROM productos WHERE id = p_id; comprobar_fila(SQL%ROWCOUNT); END;
END tienda_crud;
/

-- Datos ficticios de ejemplo.
BEGIN
  tienda_crud.crear_categoria(1, 'Material');
  tienda_crud.crear_categoria(2, 'Libros');
  tienda_crud.crear_producto(1, 1, 'Cinturon', 10);
  tienda_crud.crear_producto(2, 2, 'Manual', 5);
END;
/
COMMIT;

-- Pruebas de las ocho operaciones, de stock cero y de claves foráneas.
-- Si una comprobación falla, el script genera un error y revierte los datos de prueba.
DECLARE
  v_nombre VARCHAR2(100);
  v_categoria NUMBER;
  v_stock NUMBER;
  PROCEDURE exige(p_ok BOOLEAN, p_mensaje VARCHAR2) IS
  BEGIN
    IF p_ok IS NULL OR NOT p_ok THEN RAISE_APPLICATION_ERROR(-20002,p_mensaje); END IF;
  END;
BEGIN
  SAVEPOINT pruebas;
  tienda_crud.crear_categoria(90, 'Pruebas');
  tienda_crud.leer_categoria(90, v_nombre);
  exige(v_nombre = 'Pruebas', 'lectura de categoria');
  tienda_crud.actualizar_categoria(90, 'Pruebas CRUD');
  tienda_crud.leer_categoria(90, v_nombre);
  exige(v_nombre = 'Pruebas CRUD', 'actualizacion de categoria');
  tienda_crud.crear_producto(90, 90, 'Dato de prueba', 0);
  tienda_crud.leer_producto(90, v_categoria, v_nombre, v_stock);
  exige(v_categoria = 90 AND v_stock = 0, 'lectura y stock cero');
  tienda_crud.actualizar_producto(90, 90, 'Dato actualizado', 4);
  tienda_crud.leer_producto(90, v_categoria, v_nombre, v_stock);
  exige(v_nombre = 'Dato actualizado' AND v_stock = 4, 'actualizacion de producto');
  BEGIN
    tienda_crud.borrar_categoria(90);
    RAISE_APPLICATION_ERROR(-20002, 'Falta restriccion de integridad');
  EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2292 THEN RAISE; END IF; END;
  BEGIN
    tienda_crud.actualizar_producto(90, 90, 'Dato actualizado', -1);
    RAISE_APPLICATION_ERROR(-20002, 'Se acepto stock negativo');
  EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2290 THEN RAISE; END IF; END;
  tienda_crud.borrar_producto(90);
  BEGIN
    tienda_crud.leer_producto(90, v_categoria, v_nombre, v_stock);
    RAISE_APPLICATION_ERROR(-20002, 'No se borro producto');
  EXCEPTION WHEN NO_DATA_FOUND THEN NULL; END;
  tienda_crud.borrar_categoria(90);
  BEGIN
    tienda_crud.leer_categoria(90, v_nombre);
    RAISE_APPLICATION_ERROR(-20002, 'No se borro categoria');
  EXCEPTION WHEN NO_DATA_FOUND THEN NULL; END;
  ROLLBACK TO pruebas;
  DBMS_OUTPUT.PUT_LINE('Pruebas CRUD correctas');
EXCEPTION WHEN OTHERS THEN ROLLBACK TO pruebas; RAISE;
END;
/
