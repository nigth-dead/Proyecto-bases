/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/11_spi_customer.sql
Equipo: Equipo 1


Insertar en Sales.Customer: implementar spi_customer.
Un cliente es persona O tienda, exactamente uno.
Valida duplicados (PersonID / StoreID), existencia de PersonID,
StoreID y TerritoryID, y CreditLimit negativo.
Devuelve el identificador nuevo mediante @NuevoId OUTPUT.
Usa @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH,
transacciones y COMMIT/ROLLBACK.

AccountNumber NO se inserta: es columna calculada,
se genera sola como 'AW' + CustomerID con 8 digitos.

Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Migracion 00_migracion_customer_creditlimit.sql ya corrida
(Sales.Customer.CreditLimit existe).

Evidencia: 03_programacion_tsql\Evidencia_SP_Customer\spi_Customer.png
*/
USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'Sales.Customer')
      AND name = N'CreditLimit'
)
BEGIN
    ALTER TABLE Sales.Customer ADD CreditLimit MONEY NULL;
    PRINT N'Columna Sales.Customer.CreditLimit agregada (MONEY NULL).';
END;
ELSE
BEGIN
    PRINT N'La columna Sales.Customer.CreditLimit ya existe. No se hizo nada.';
END;
GO

SELECT
    c.name AS Columna,
    TYPE_NAME(c.user_type_id) AS Tipo,
    c.is_nullable AS PermiteNull
FROM sys.columns AS c
WHERE c.object_id = OBJECT_ID(N'Sales.Customer')
  AND c.name = N'CreditLimit';
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE Sales.spi_customer
    @PersonID INT = NULL,
    @StoreID INT = NULL,
    @TerritoryID INT,
    @CreditLimit MONEY = NULL,
    @NuevoId INT OUTPUT,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @NuevoId = NULL;

    -- Un cliente es persona O tienda, exactamente uno.
    IF (@PersonID IS NULL AND @StoreID IS NULL)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente debe tener PersonID o StoreID, exactamente uno.';
        RETURN;
    END;

    IF (@PersonID IS NOT NULL AND @StoreID IS NOT NULL)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente no puede tener PersonID y StoreID a la vez.';
        RETURN;
    END;

    IF @TerritoryID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El TerritoryID es obligatorio.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM Sales.SalesTerritory WHERE TerritoryID = @TerritoryID)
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
       AND EXISTS (SELECT 1 FROM Sales.Customer WHERE PersonID = @PersonID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe un cliente con ese PersonID.';
        RETURN;
    END;

    IF @StoreID IS NOT NULL
       AND EXISTS (SELECT 1 FROM Sales.Customer WHERE StoreID = @StoreID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe un cliente con ese StoreID.';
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

        -- AccountNumber NO se inserta: es columna calculada,
        -- SQL Server la genera como 'AW' + CustomerID con 8 digitos.
        INSERT INTO Sales.Customer
            (PersonID, StoreID, TerritoryID, CreditLimit)
        VALUES
            (@PersonID, @StoreID, @TerritoryID, @CreditLimit);

        SET @NuevoId = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SET @Estado = 200;
        SET @Mensaje = N'Cliente creado correctamente.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @NuevoId = NULL;
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
GO
