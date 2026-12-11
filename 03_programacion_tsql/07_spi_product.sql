/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 07_spi_product.sql
Equipo: PENDIENTE

TODO: Insertar en Production.Product: implementar spi_product con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Devolver el identificador nuevo mediante OUTPUT; revisar cómo lo genera el modelo. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/

CREATE OR ALTER PROCEDURE Production.spi_product
    @Name NVARCHAR(50),
    @ProductNumber NVARCHAR(25),
    @MakeFlag BIT = 1,
    @FinishedGoodsFlag BIT = 1,
    @Color NVARCHAR(15) = NULL,
    @SafetyStockLevel SMALLINT,
    @ReorderPoint SMALLINT,
    @StandardCost MONEY,
    @ListPrice MONEY,
    @Size NVARCHAR(5) = NULL,
    @SizeUnitMeasureCode NCHAR(3) = NULL,
    @WeightUnitMeasureCode NCHAR(3) = NULL,
    @Weight DECIMAL(8, 2) = NULL,
    @DaysToManufacture INT,
    @ProductLine NCHAR(2) = NULL,
    @Class NCHAR(2) = NULL,
    @Style NCHAR(2) = NULL,
    @ProductSubcategoryID INT = NULL,
    @ProductModelID INT = NULL,
    @SellStartDate DATETIME,
    @SellEndDate DATETIME = NULL,
    @NuevoId INT OUTPUT,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    IF @Name IS NULL OR @Name = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El nombre del producto es obligatorio.';
        RETURN;
    END;

    IF @ProductNumber IS NULL OR @ProductNumber = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El numero de producto es obligatorio.';
        RETURN;
    END;

    IF @SafetyStockLevel IS NULL OR @SafetyStockLevel < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El nivel de stock de seguridad es obligatorio y no puede ser negativo.';
        RETURN;
    END;

    IF @ReorderPoint IS NULL OR @ReorderPoint < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El punto de reorden es obligatorio y no puede ser negativo.';
        RETURN;
    END;

    IF @StandardCost IS NULL OR @StandardCost < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El costo estandar es obligatorio y no puede ser negativo.';
        RETURN;
    END;

    IF @ListPrice IS NULL OR @ListPrice < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El precio de lista es obligatorio y no puede ser negativo.';
        RETURN;
    END;

    IF @DaysToManufacture IS NULL OR @DaysToManufacture < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Los dias de fabricacion son obligatorios y no pueden ser negativos.';
        RETURN;
    END;

    IF @SellStartDate IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de inicio de venta es obligatoria.';
        RETURN;
    END;

    IF @SellEndDate IS NOT NULL AND @SellEndDate < @SellStartDate
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de fin de venta no puede ser anterior a la fecha de inicio.';
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM Production.Product WHERE ProductNumber = @ProductNumber)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe un producto con ese numero de producto.';
        RETURN;
    END;

    IF @ProductSubcategoryID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Production.ProductSubcategory WHERE ProductSubcategoryID = @ProductSubcategoryID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La subcategoria de producto no existe.';
        RETURN;
    END;

    IF @ProductModelID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Production.ProductModel WHERE ProductModelID = @ProductModelID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El modelo de producto no existe.';
        RETURN;
    END;

    IF @SizeUnitMeasureCode IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Production.UnitMeasure WHERE UnitMeasureCode = @SizeUnitMeasureCode)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La unidad de medida de tamano no existe.';
        RETURN;
    END;

    IF @WeightUnitMeasureCode IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Production.UnitMeasure WHERE UnitMeasureCode = @WeightUnitMeasureCode)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La unidad de medida de peso no existe.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Production.Product
            (Name, ProductNumber, MakeFlag, FinishedGoodsFlag, Color,
             SafetyStockLevel, ReorderPoint, StandardCost, ListPrice,
             Size, SizeUnitMeasureCode, WeightUnitMeasureCode, Weight,
             DaysToManufacture, ProductLine, Class, Style,
             ProductSubcategoryID, ProductModelID,
             SellStartDate, SellEndDate)
        VALUES
            (@Name, @ProductNumber, @MakeFlag, @FinishedGoodsFlag, @Color,
             @SafetyStockLevel, @ReorderPoint, @StandardCost, @ListPrice,
             @Size, @SizeUnitMeasureCode, @WeightUnitMeasureCode, @Weight,
             @DaysToManufacture, @ProductLine, @Class, @Style,
             @ProductSubcategoryID, @ProductModelID,
             @SellStartDate, @SellEndDate);

        SET @NuevoId = SCOPE_IDENTITY();

        COMMIT TRANSACTION;
        SET @Estado = 200;
        SET @Mensaje = N'Producto creado correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        SET @NuevoId = NULL;
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;