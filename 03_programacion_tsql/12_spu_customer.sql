/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 12_spu_customer.sql
Equipo: PENDIENTE

TODO: Actualizar en Sales.Customer: implementar spu_customer con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/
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
