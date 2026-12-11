/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 11_spi_customer.sql
Equipo: PENDIENTE

TODO: Insertar en Sales.Customer: implementar spi_customer con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Devolver el identificador nuevo mediante OUTPUT; revisar cómo lo genera el modelo. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/
/*


Precondiciones:
- Base AdventureWorks2014 restaurada y limpia (fase 01).
- Migracion 00_migracion_customer_creditlimit.sql ya corrida:
  Sales.Customer.CreditLimit (MONEY NULL) existe.
- dbo.fn_EvaluarCredito ya creada (01_funciones_escalares.sql).
- Conexion con permisos de escritura (sa o db_owner).
- Un cliente es UNA persona O UNA tienda, nunca ambas y nunca ninguna:
  @PersonID o @StoreID, exactamente uno, y debe existir.
  PersonID referencia a Person.Person, StoreID a Sales.Store.

Parametros y resultados esperados:
- @Estado 200 si se creo el cliente (@NuevoId con el CustomerID nuevo),
  400 si falla una validacion (sin persona ni tienda, ambas a la vez,
  persona/tienda/territorio inexistente, persona o tienda ya cliente,
  AccountNumber duplicado, CreditLimit negativo),
  500 si ocurre un error del servidor.
- @AccountNumber es opcional: si viene NULL se genera 'AW' + el siguiente
  CustomerID con 8 digitos (AW00030119, ...), como en AdventureWorks.
- @CreditLimit es opcional (NULL = sin limite registrado;
  fn_EvaluarCredito(NULL) devuelve NULL).

Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Customer\spi_Customer.png
*/

/*

MIGRACION - Sales.Customer.CreditLimit

Decision documentada (aprobada por Kendar, 2026-12-11):
Sales.Customer en AdventureWorks2014 NO tiene columna CreditLimit, y
FirstName / MiddleName viven en Person.Person via PersonID.
El enunciado pide que sps_customer devuelva Id, FirstName, MiddleName,
AccountNumber, CreditLimit y el estatus de credito con
dbo.fn_EvaluarCredito (umbral $7,500).

Por eso se agrega la columna aqui, antes de crear los SPs 11-14:
  ALTER TABLE Sales.Customer ADD CreditLimit MONEY NULL;

- MONEY NULL: los clientes que ya existian quedan con CreditLimit NULL,
  y fn_EvaluarCredito(NULL) devuelve NULL, segun su contrato.
  No se inventa un limite para los clientes historicos.
- Los SPs nuevos reciben @CreditLimit como parametro y lo guardan.
- Correr este archivo UNA sola vez, antes de los archivos 11-14.
  Es idempotente: si la columna ya existe, no hace nada.
- No toca ninguna otra tabla ni columna.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01),
conexion con permisos de escritura (sa o db_owner).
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
    @AccountNumber VARCHAR(10) = NULL,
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

    IF @AccountNumber IS NOT NULL
       AND EXISTS (SELECT 1 FROM Sales.Customer WHERE AccountNumber = @AccountNumber)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe un cliente con ese AccountNumber.';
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

        -- AccountNumber automatico si no viene: 'AW' + siguiente CustomerID.
        IF @AccountNumber IS NULL
        BEGIN
            SET @AccountNumber = N'AW' + RIGHT(
                N'00000000' + CAST(
                    (SELECT ISNULL(MAX(CustomerID), 0) + 1 FROM Sales.Customer)
                    AS NVARCHAR(10)),
                8);
        END;

        INSERT INTO Sales.Customer
            (PersonID, StoreID, TerritoryID, AccountNumber, CreditLimit)
        VALUES
            (@PersonID, @StoreID, @TerritoryID, @AccountNumber, @CreditLimit);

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
