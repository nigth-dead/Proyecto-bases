/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/12_spu_customer.sql
Equipo: Equipo 1


Actualizar en Sales.Customer: implementar spu_customer.
Actualizacion parcial, NULL = mantener el valor actual.
Valida que el cliente exista, duplicados (PersonID / StoreID),
existencia de PersonID, StoreID y TerritoryID, y CreditLimit negativo.
Usa @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH,
transacciones y COMMIT/ROLLBACK.

AccountNumber NO se actualiza: es columna calculada.

Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Migracion 00_migracion_customer_creditlimit.sql ya corrida
(Sales.Customer.CreditLimit existe).

Evidencia: 03_programacion_tsql\Evidencia_SP_Customer\spu_Customer.png
*/
USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE Sales.spu_customer
    @CustomerID INT,
    @PersonID INT = NULL,
    @StoreID INT = NULL,
    @TerritoryID INT = NULL,
    @CreditLimit MONEY = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @CustomerID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El CustomerID es obligatorio.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM Sales.Customer WHERE CustomerID = @CustomerID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente no existe.';
        RETURN;
    END;

    -- Valores efectivos despues del cambio, para validar la regla
    -- "persona O tienda, exactamente uno".
    DECLARE @PersonIDEf INT;
    DECLARE @StoreIDEf INT;

    SELECT @PersonIDEf = PersonID, @StoreIDEf = StoreID
    FROM Sales.Customer
    WHERE CustomerID = @CustomerID;

    SET @PersonIDEf = ISNULL(@PersonID, @PersonIDEf);
    SET @StoreIDEf = ISNULL(@StoreID, @StoreIDEf);

    IF (@PersonIDEf IS NULL AND @StoreIDEf IS NULL)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente debe tener PersonID o StoreID, exactamente uno.';
        RETURN;
    END;

    IF (@PersonIDEf IS NOT NULL AND @StoreIDEf IS NOT NULL)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente no puede tener PersonID y StoreID a la vez.';
        RETURN;
    END;

    IF @TerritoryID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Sales.SalesTerritory WHERE TerritoryID = @TerritoryID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El territorio no existe.';
        RETURN;
    END;

    IF @PersonID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Person.Person WHERE BusinessEntityID = @PersonID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La persona no existe.';
        RETURN;
    END;

    IF @StoreID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Sales.Store WHERE BusinessEntityID = @StoreID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La tienda no existe.';
        RETURN;
    END;

    IF @PersonID IS NOT NULL
       AND EXISTS (SELECT 1 FROM Sales.Customer
                   WHERE PersonID = @PersonID AND CustomerID <> @CustomerID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe otro cliente con ese PersonID.';
        RETURN;
    END;

    IF @StoreID IS NOT NULL
       AND EXISTS (SELECT 1 FROM Sales.Customer
                   WHERE StoreID = @StoreID AND CustomerID <> @CustomerID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe otro cliente con ese StoreID.';
        RETURN;
    END;

    IF @CreditLimit IS NOT NULL AND @CreditLimit < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El limite de credito no puede ser negativo.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE Sales.Customer
        SET PersonID = ISNULL(@PersonID, PersonID),
            StoreID = ISNULL(@StoreID, StoreID),
            TerritoryID = ISNULL(@TerritoryID, TerritoryID),
            CreditLimit = ISNULL(@CreditLimit, CreditLimit),
            ModifiedDate = GETDATE()
        WHERE CustomerID = @CustomerID;

        COMMIT TRANSACTION;

        SET @Estado = 200;
        SET @Mensaje = N'Cliente actualizado correctamente.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
GO
