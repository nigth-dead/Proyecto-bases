/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 09_spd_product.sql
Equipo: PENDIENTE

TODO: Eliminar en Production.Product: implementar spd_product con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/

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