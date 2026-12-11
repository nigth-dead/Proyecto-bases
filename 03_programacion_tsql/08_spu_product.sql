/*
Proyecto integrador ABD
Archivo: 08_spu_product.sql
Equipo: Equipo 1

Precondiciones: Base AdventureWorks2014 restaurada y limpia, producto existente en Production.Product, conexion con permisos de escritura.
Parametros y resultados esperados: @Estado 200 si se actualizo el producto, 400 si el producto no existe o si un valor enviado no pasa la validacion, 500 si ocurre un error interno. Actualizacion parcial: NULL es conservar el valor actual.
Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Product\spu_Product.png
*/
USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
    
CREATE OR ALTER PROCEDURE Production.spu_product
    @ProductID INT,
    @Name NVARCHAR(50) = NULL,
    @ProductNumber NVARCHAR(25) = NULL,
    @MakeFlag BIT = NULL,
    @FinishedGoodsFlag BIT = NULL,
    @Color NVARCHAR(15) = NULL,
    @SafetyStockLevel SMALLINT = NULL,
    @ReorderPoint SMALLINT = NULL,
    @StandardCost MONEY = NULL,
    @ListPrice MONEY = NULL,
    @Size NVARCHAR(5) = NULL,
    @SizeUnitMeasureCode NCHAR(3) = NULL,
    @WeightUnitMeasureCode NCHAR(3) = NULL,
    @Weight DECIMAL(8, 2) = NULL,
    @DaysToManufacture INT = NULL,
    @ProductLine NCHAR(2) = NULL,
    @Class NCHAR(2) = NULL,
    @Style NCHAR(2) = NULL,
    @ProductSubcategoryID INT = NULL,
    @ProductModelID INT = NULL,
    @SellStartDate DATETIME = NULL,
    @SellEndDate DATETIME = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    -- Existencia
    IF @ProductID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El ProductID es obligatorio.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM Production.Product WHERE ProductID = @ProductID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El producto no existe.';
        RETURN;
    END;

    -- Fechas efectivas para validar el rango
    DECLARE @SellStartDateActual DATETIME;
    DECLARE @SellEndDateActual DATETIME;
    SELECT @SellStartDateActual = SellStartDate, @SellEndDateActual = SellEndDate
    FROM Production.Product
    WHERE ProductID = @ProductID;

    DECLARE @SellStartDateEf DATETIME = ISNULL(@SellStartDate, @SellStartDateActual);
    DECLARE @SellEndDateEf DATETIME = ISNULL(@SellEndDate, @SellEndDateActual);

    -- Validaciones (400). Solo se validan los valores enviados.
    IF @Name IS NOT NULL AND NULLIF(LTRIM(RTRIM(@Name)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El nombre del producto no puede quedar vacio.';
        RETURN;
    END;

    IF @ProductNumber IS NOT NULL AND NULLIF(LTRIM(RTRIM(@ProductNumber)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El numero de producto no puede quedar vacio.';
        RETURN;
    END;

    IF @SafetyStockLevel IS NOT NULL AND @SafetyStockLevel < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El nivel de stock de seguridad no puede ser negativo.';
        RETURN;
    END;

    IF @ReorderPoint IS NOT NULL AND @ReorderPoint < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El punto de reorden no puede ser negativo.';
        RETURN;
    END;

    IF @StandardCost IS NOT NULL AND @StandardCost < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El costo estandar no puede ser negativo.';
        RETURN;
    END;

    IF @ListPrice IS NOT NULL AND @ListPrice < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El precio de lista no puede ser negativo.';
        RETURN;
    END;

    IF @DaysToManufacture IS NOT NULL AND @DaysToManufacture < 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Los dias de fabricacion no pueden ser negativos.';
        RETURN;
    END;

    IF @SellEndDateEf IS NOT NULL AND @SellEndDateEf < @SellStartDateEf
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de fin de venta no puede ser anterior a la fecha de inicio.';
        RETURN;
    END;

    IF @ProductNumber IS NOT NULL
       AND EXISTS (SELECT 1 FROM Production.Product
                   WHERE ProductNumber = @ProductNumber
                     AND ProductID <> @ProductID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe otro producto con ese numero de producto.';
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

    -- Actualizacion en transaccion
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE Production.Product
        SET Name = ISNULL(@Name, Name),
            ProductNumber = ISNULL(@ProductNumber, ProductNumber),
            MakeFlag = ISNULL(@MakeFlag, MakeFlag),
            FinishedGoodsFlag = ISNULL(@FinishedGoodsFlag, FinishedGoodsFlag),
            Color = ISNULL(@Color, Color),
            SafetyStockLevel = ISNULL(@SafetyStockLevel, SafetyStockLevel),
            ReorderPoint = ISNULL(@ReorderPoint, ReorderPoint),
            StandardCost = ISNULL(@StandardCost, StandardCost),
            ListPrice = ISNULL(@ListPrice, ListPrice),
            Size = ISNULL(@Size, Size),
            SizeUnitMeasureCode = ISNULL(@SizeUnitMeasureCode, SizeUnitMeasureCode),
            WeightUnitMeasureCode = ISNULL(@WeightUnitMeasureCode, WeightUnitMeasureCode),
            Weight = ISNULL(@Weight, Weight),
            DaysToManufacture = ISNULL(@DaysToManufacture, DaysToManufacture),
            ProductLine = ISNULL(@ProductLine, ProductLine),
            Class = ISNULL(@Class, Class),
            Style = ISNULL(@Style, Style),
            ProductSubcategoryID = ISNULL(@ProductSubcategoryID, ProductSubcategoryID),
            ProductModelID = ISNULL(@ProductModelID, ProductModelID),
            SellStartDate = ISNULL(@SellStartDate, SellStartDate),
            SellEndDate = ISNULL(@SellEndDate, SellEndDate),
            ModifiedDate = GETDATE()
        WHERE ProductID = @ProductID;

        COMMIT TRANSACTION;

        SET @Estado = 200;
        SET @Mensaje = N'Producto actualizado correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;

        SET @Estado = 500;
        SET @Mensaje = N'Error interno: ' + ERROR_MESSAGE();
    END CATCH;
END;
