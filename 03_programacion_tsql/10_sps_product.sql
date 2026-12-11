/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 10_sps_product.sql
Equipo: PENDIENTE

TODO: Consultar en Production.Product: implementar sps_product con esquema explícito. Permitir uno o todos mediante parámetros opcionales e ISNULL; invocar la UDF correspondiente y devolver las columnas solicitadas. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/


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