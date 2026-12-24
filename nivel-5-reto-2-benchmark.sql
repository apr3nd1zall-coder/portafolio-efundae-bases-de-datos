SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SELECT CAST(SERVERPROPERTY('ProductVersion') AS varchar(32)) AS version;
CREATE TABLE dbo.ClientesR5 (ClienteID int PRIMARY KEY, Nombre varchar(60) NOT NULL, Email varchar(80) NOT NULL, Ciudad varchar(30) NOT NULL);
CREATE TABLE dbo.PedidosR5 (PedidoID int PRIMARY KEY, ClienteID int NOT NULL REFERENCES dbo.ClientesR5(ClienteID), FechaPedido date NOT NULL, Monto decimal(12,2) NOT NULL, Estado varchar(12) NOT NULL);
WITH d AS (SELECT n FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n))
INSERT dbo.ClientesR5 SELECT n, CONCAT('Cliente ',n), CONCAT('c',n,'@example.test'), 'Kyoto' FROM (SELECT 1+a.n+10*b.n+100*c.n+1000*e.n n FROM d a CROSS JOIN d b CROSS JOIN d c CROSS JOIN d e) t;
WITH d AS (SELECT n FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n))
INSERT dbo.PedidosR5
SELECT n,CASE WHEN n%8=0 THEN 1+(n/8)%200 ELSE 1+(n*37+n/17)%10000 END,DATEADD(day, CASE WHEN n%8=0 THEN n%365 ELSE 365+n%1095 END,CONVERT(date,'20220101')),
       CASE WHEN n%71=0 THEN 1100+n%300 ELSE 5+n%900 END,
       CASE WHEN n%29=0 THEN 'Enviado' ELSE 'Pendiente' END
FROM (SELECT 1+a.n+10*b.n+100*c.n+1000*e.n+10000*f.n n FROM d a CROSS JOIN d b CROSS JOIN d c CROSS JOIN d e CROSS JOIN d f) t;
UPDATE STATISTICS dbo.ClientesR5 WITH FULLSCAN;
UPDATE STATISTICS dbo.PedidosR5 WITH FULLSCAN;
PRINT 'Monto_antes';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT PedidoID,ClienteID,FechaPedido,Monto,Estado INTO #Montoantes FROM dbo.PedidosR5 WHERE Monto>1000;
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(PedidoID,ClienteID,FechaPedido,Monto,Estado)) AS huella FROM #Montoantes;

PRINT 'Enviados_antes';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT c.Nombre,p.FechaPedido,p.Monto INTO #Enviadosantes FROM dbo.ClientesR5 c JOIN dbo.PedidosR5 p ON c.ClienteID=p.ClienteID WHERE p.Estado='Enviado';
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(Nombre,FechaPedido,Monto)) AS huella FROM #Enviadosantes;

PRINT 'Anual_antes';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT ClienteID,COUNT(*) AS NumPedidos INTO #Anualantes FROM dbo.PedidosR5 WHERE FechaPedido>='20220101' AND FechaPedido<'20230101' GROUP BY ClienteID HAVING COUNT(*)>5;
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(ClienteID,NumPedidos)) AS huella FROM #Anualantes;
-- Q1: índice de cobertura por importe.
CREATE INDEX IX_R5_Monto ON dbo.PedidosR5(Monto) INCLUDE(ClienteID,FechaPedido,Estado);
-- Q2: estado, clave del JOIN y columnas devueltas por Pedidos.
CREATE INDEX IX_R5_Estado_Cliente ON dbo.PedidosR5(Estado,ClienteID) INCLUDE(FechaPedido,Monto);
-- Q3: rango por fecha y cobertura de la clave de agrupación.
CREATE INDEX IX_R5_Fecha_Cliente ON dbo.PedidosR5(FechaPedido,ClienteID);
UPDATE STATISTICS dbo.PedidosR5 WITH FULLSCAN;
PRINT 'Monto_despues';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT PedidoID,ClienteID,FechaPedido,Monto,Estado INTO #Montodespues FROM dbo.PedidosR5 WHERE Monto>1000;
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(PedidoID,ClienteID,FechaPedido,Monto,Estado)) AS huella FROM #Montodespues;

PRINT 'Enviados_despues';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT c.Nombre,p.FechaPedido,p.Monto INTO #Enviadosdespues FROM dbo.ClientesR5 c JOIN dbo.PedidosR5 p ON c.ClienteID=p.ClienteID WHERE p.Estado='Enviado';
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(Nombre,FechaPedido,Monto)) AS huella FROM #Enviadosdespues;

PRINT 'Anual_despues';
SET STATISTICS PROFILE ON;
SET STATISTICS IO ON;
SELECT ClienteID,COUNT(*) AS NumPedidos INTO #Anualdespues FROM dbo.PedidosR5 WHERE FechaPedido>='20220101' AND FechaPedido<'20230101' GROUP BY ClienteID HAVING COUNT(*)>5;
SET STATISTICS IO OFF;
SET STATISTICS PROFILE OFF;
SELECT COUNT(*) AS filas,CHECKSUM_AGG(BINARY_CHECKSUM(ClienteID,NumPedidos)) AS huella FROM #Anualdespues;
