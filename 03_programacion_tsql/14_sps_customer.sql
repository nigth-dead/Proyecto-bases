/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 14_sps_customer.sql
Equipo: PENDIENTE

TODO: Consultar en Sales.Customer: implementar sps_customer con esquema explícito. Permitir uno o todos mediante parámetros opcionales e ISNULL; invocar la UDF correspondiente y devolver las columnas solicitadas. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/

Precondiciones:
- Base AdventureWorks2014 restaurada y limpia (fase 01).
- Migracion 00_migracion_customer_creditlimit.sql ya corrida.
- dbo.fn_EvaluarCredito ya creada (01_funciones_escalares.sql).

Parametros y resultados esperados:
- @Estado 200 con el resultado de la consulta,
  400 si se pide un CustomerID que no existe,
  500 si ocurre un error interno.
- Sin @CustomerID devuelve todos los clientes;
  con @CustomerID devuelve solo ese.
- Devuelve Id, FirstName, MiddleName, LastName, Tienda, AccountNumber,
  CreditLimit y EstatusCredito (dbo.fn_EvaluarCredito, umbral $7,500).
- FirstName / MiddleName vienen de Person.Person via PersonID.
  Un cliente de tienda no tiene persona: FirstName y MiddleName salen NULL
  y el nombre de la tienda sale en Tienda.

Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Customer\sps_Customer.png
*/

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE Sales.sps_customer
    @CustomerID INT = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @CustomerID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Sales.Customer WHERE CustomerID = @CustomerID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente no existe.';
        RETURN;
    END;

    BEGIN TRY
        SELECT c.CustomerID AS Id,
               p.FirstName,
               p.MiddleName,
               p.LastName,
               s.Name AS Tienda,
               c.AccountNumber,
               c.CreditLimit,
               dbo.fn_EvaluarCredito(c.CreditLimit) AS EstatusCredito
        FROM Sales.Customer AS c
        LEFT JOIN Person.Person AS p
            ON p.BusinessEntityID = c.PersonID
        LEFT JOIN Sales.Store AS s
            ON s.BusinessEntityID = c.StoreID
        WHERE c.CustomerID = ISNULL(@CustomerID, c.CustomerID)
        ORDER BY c.CustomerID;

        SET @Estado = 200;
        SET @Mensaje = N'Consulta realizada correctamente.';
    END TRY
    BEGIN CATCH
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
GO
