/*
Proyecto integrador ABD
Archivo de pruebas: 03_programacion_tsql/15_pruebas_customer.sql
Equipo: Equipo 1
Rol: Ingeniero de Programacion T-SQL y Respaldos (Kendar Strop, S24013382)

Pruebas de Customer (200 / 400 / 500) para pegar en los notebooks
01_test_transactions.ipynb y 02_test_selects.ipynb, y para correr
directo en VS Code como evidencia.

Orden de ejecucion: 00_migracion, 11, 12, 13, 14 y la vista nueva
en 02_vistas.sql, todo como sa.

IMPORTANTE sobre las fechas en EXEC: en un EXEC con parametros
nombrados NO se puede pasar GETDATE() directo (Msg 102). Por eso
aqui no se usa GETDATE() dentro de ningun EXEC.

Caso de prueba: se crea un cliente de persona con AccountNumber
AW99990001 y CreditLimit 8000 (Aprobado, >= 7500). Al final se
elimina con spd_customer, para dejar la base limpia. El cliente
de prueba NO debe ser uno que ya tenga ventas: se usa una persona
que todavia no es cliente, buscada en el paso 0.
*/

SELECT TOP 1 BusinessEntityID AS PersonID_Libre
FROM Person.Person
WHERE BusinessEntityID NOT IN (
    SELECT PersonID FROM Sales.Customer WHERE PersonID IS NOT NULL
)
ORDER BY BusinessEntityID;

SELECT TOP 1 BusinessEntityID AS StoreID_Libre
FROM Sales.Store
WHERE BusinessEntityID NOT IN (
    SELECT StoreID FROM Sales.Customer WHERE StoreID IS NOT NULL
)
ORDER BY BusinessEntityID;

SELECT TerritoryID, Name AS Territorio
FROM Sales.SalesTerritory
WHERE TerritoryID = 1;
GO

-- Copiar aqui los IDs del paso 0 y usarlos abajo.
-- En AdventureWorks2014, PersonID libre tipico: 1 (Ken Sanchez, empleado,
-- no es cliente). Si el paso 0 te da otros IDs, usa esos.

-- ============================================================
-- Caso 1. spi_customer valido, persona, CreditLimit 8000 -> 200
-- ============================================================
DECLARE @NuevoId INT, @Estado INT, @Mensaje NVARCHAR(4000);
EXEC Sales.spi_customer
    @PersonID = 1,
    @StoreID = NULL,
    @TerritoryID = 1,
    @CreditLimit = 8000,
    @NuevoId = @NuevoId OUTPUT,
    @Estado = @Estado OUTPUT,
    @Mensaje = @Mensaje OUTPUT;
SELECT @Estado AS Estado, @Mensaje AS Mensaje, @NuevoId AS CustomerID_Prueba;
-- Esperado: Estado 200, CustomerID_Prueba = el ID nuevo.
-- Su AccountNumber se genera sola: 'AW' + ese ID con 8 digitos.
-- Guardar ese ID: es el @CustomerID de los casos 2-8.

-- Ver el cliente creado, con su AccountNumber generado:
DECLARE @Estado1b INT, @Mensaje1b NVARCHAR(4000);
EXEC Sales.sps_customer
    @CustomerID = NULL,
    @Estado = @Estado1b OUTPUT,
    @Mensaje = @Mensaje1b OUTPUT;
-- Buscar en el resultado la fila del CustomerID_Prueba:
-- CreditLimit 8000, EstatusCredito 'Aprobado'.

-- ============================================================
-- Caso 2. spi_customer duplicado, misma persona -> 400
-- ============================================================
DECLARE @NuevoId2 INT, @Estado2 INT, @Mensaje2 NVARCHAR(4000);
EXEC Sales.spi_customer
    @PersonID = 1,
    @StoreID = NULL,
    @TerritoryID = 1,
    @CreditLimit = 5000,
    @NuevoId = @NuevoId2 OUTPUT,
    @Estado = @Estado2 OUTPUT,
    @Mensaje = @Mensaje2 OUTPUT;
SELECT @Estado2 AS Estado, @Mensaje2 AS Mensaje, @NuevoId2 AS NuevoId;
-- Esperado: Estado 400, NuevoId NULL, 'Ya existe un cliente con ese PersonID.'

-- ============================================================
-- Caso 3. spi_customer sin persona ni tienda -> 400
-- ============================================================
DECLARE @NuevoId3 INT, @Estado3 INT, @Mensaje3 NVARCHAR(4000);
EXEC Sales.spi_customer
    @PersonID = NULL,
    @StoreID = NULL,
    @TerritoryID = 1,
    @CreditLimit = 5000,
    @NuevoId = @NuevoId3 OUTPUT,
    @Estado = @Estado3 OUTPUT,
    @Mensaje = @Mensaje3 OUTPUT;
SELECT @Estado3 AS Estado, @Mensaje3 AS Mensaje;
-- Esperado: Estado 400.

-- ============================================================
-- Caso 4. spi_customer con territorio inexistente -> 400
-- ============================================================
DECLARE @NuevoId4 INT, @Estado4 INT, @Mensaje4 NVARCHAR(4000);
EXEC Sales.spi_customer
    @PersonID = 3,
    @StoreID = NULL,
    @TerritoryID = 999,
    @CreditLimit = 5000,
    @NuevoId = @NuevoId4 OUTPUT,
    @Estado = @Estado4 OUTPUT,
    @Mensaje = @Mensaje4 OUTPUT;
SELECT @Estado4 AS Estado, @Mensaje4 AS Mensaje;
-- Esperado: Estado 400.

-- ============================================================
-- Caso 5. sps_customer con ID inexistente -> 400
-- ============================================================
DECLARE @Estado5 INT, @Mensaje5 NVARCHAR(4000);
EXEC Sales.sps_customer
    @CustomerID = 999999,
    @Estado = @Estado5 OUTPUT,
    @Mensaje = @Mensaje5 OUTPUT;
SELECT @Estado5 AS Estado, @Mensaje5 AS Mensaje;
-- Esperado: Estado 400.

-- ============================================================
-- Caso 6. spu_customer, bajar el limite a 5000 -> 200, No aprobado
-- Reemplazar <CustomerID_Prueba> por el ID del caso 1.
-- ============================================================
-- DECLARE @Estado6 INT, @Mensaje6 NVARCHAR(4000);
-- EXEC Sales.spu_customer
--     @CustomerID = <CustomerID_Prueba>,
--     @CreditLimit = 5000,
--     @Estado = @Estado6 OUTPUT,
--     @Mensaje = @Mensaje6 OUTPUT;
-- SELECT @Estado6 AS Estado, @Mensaje6 AS Mensaje;
-- Esperado: Estado 200. Despues, sps_customer debe mostrar
-- CreditLimit 5000 y EstatusCredito 'No aprobado'.

-- ============================================================
-- Caso 7. spd_customer del cliente de prueba -> 200, limpieza
-- Reemplazar <CustomerID_Prueba> por el ID del caso 1.
-- ============================================================
-- DECLARE @Estado7 INT, @Mensaje7 NVARCHAR(4000);
-- EXEC Sales.spd_customer
--     @CustomerID = <CustomerID_Prueba>,
--     @Estado = @Estado7 OUTPUT,
--     @Mensaje = @Mensaje7 OUTPUT;
-- SELECT @Estado7 AS Estado, @Mensaje7 AS Mensaje;
-- Esperado: Estado 200. Si se vuelve a correr, Estado 400
-- (el cliente ya no existe).

-- ============================================================
-- Caso 8. Vista vw_ClientesTerritorios
-- ============================================================
SELECT TOP 5 Id, AccountNumber, Nombre, Apellido, Tienda,
       Territorio, PaisRegion, CreditLimit, EstatusCredito
FROM dbo.vw_ClientesTerritorios
ORDER BY Id;
-- Esperado: 5 filas, con Territorio y PaisRegion llenos.
