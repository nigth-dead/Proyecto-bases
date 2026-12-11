/*
Proyecto integrador ABD
Archivo: 10_sps_product.sql
Equipo: Equipo 1

Precondiciones: Base AdventureWorks2014 restaurada y limpia, dbo.fn_CalcularPrecioConIVA creada.
Parametros y resultados esperados: @Estado 200 con el resultado de la consulta, 400 si se pide un ProductID que no existe, 500 si ocurre un error interno. Sin @ProductID devuelve todos los productos; con @ProductID devuelve solo ese. Devuelve Id, Name, ProductNumber, PrecioLista y PrecioConIVA.
Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Product\sps_Product.png
*/
USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
    
CREATE OR ALTER PROCEDURE Production.sps_product
    @ProductID INT = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN

    IF @ProductID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Production.Product WHERE ProductID = @ProductID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El producto no existe.';
        RETURN;
    END;

    BEGIN TRY
        SELECT p.ProductID AS Id,
               p.Name,
               p.ProductNumber,
               p.ListPrice AS PrecioLista,
               dbo.fn_CalcularPrecioConIVA(p.ListPrice) AS PrecioConIVA
        FROM Production.Product AS p
        WHERE p.ProductID = ISNULL(@ProductID, p.ProductID)
        ORDER BY p.Name;

        SET @Estado = 200;
        SET @Mensaje = N'Consulta realizada correctamente.';
    END TRY
    BEGIN CATCH
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
