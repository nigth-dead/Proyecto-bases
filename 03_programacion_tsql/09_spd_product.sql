/*
Proyecto integrador ABD
Archivo: 09_spd_product.sql
Equipo: Equipo 1

Precondiciones: Base AdventureWorks2014 restaurada y limpia, producto existente en Production.Product, conexion con permisos de escritura.
Parametros y resultados esperados: @Estado 200 si se dio de baja el producto, 400 si el producto no existe o si ya estaba dado de baja, 500 si ocurre un error interno. Baja logica: se marca DiscontinuedDate con la fecha actual, no es DELETE fisico.
Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Product\spd_Product.png
*/
USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
    
CREATE OR ALTER PROCEDURE Production.spd_product
    @ProductID INT,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    -- Verifica existencia y estado actual del producto
    IF @ProductID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El ProductID es obligatorio.';
        RETURN;
    END;

    DECLARE @DiscontinuedDateActual DATETIME;
    DECLARE @Existe BIT = 0;

    SELECT @DiscontinuedDateActual = DiscontinuedDate, @Existe = 1
    FROM Production.Product
    WHERE ProductID = @ProductID;

    IF @Existe = 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El producto no existe.';
        RETURN;
    END;

    IF @DiscontinuedDateActual IS NOT NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El producto ya esta dado de baja.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE Production.Product
        SET DiscontinuedDate = GETDATE(),
            ModifiedDate = GETDATE()
        WHERE ProductID = @ProductID;

        COMMIT TRANSACTION;
        SET @Estado = 200;
        SET @Mensaje = N'Producto dado de baja correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
