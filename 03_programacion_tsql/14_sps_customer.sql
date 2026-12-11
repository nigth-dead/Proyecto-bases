/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/14_sps_customer.sql
Equipo: Equipo 1


Consultar en Sales.Customer: implementar sps_customer.
Permite uno o todos mediante @CustomerID opcional e ISNULL.
Devuelve Id, FirstName, MiddleName, LastName, Tienda,
AccountNumber, CreditLimit y EstatusCredito
(dbo.fn_EvaluarCredito, umbral $7,500).
Usa @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH.

Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Migracion 00_migracion_customer_creditlimit.sql ya corrida
(Sales.Customer.CreditLimit existe) y dbo.fn_EvaluarCredito ya creada.

Evidencia: 03_programacion_tsql\Evidencia_SP_Customer\sps_Customer.png
*/
USE AdventureWorks2014;
GO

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
