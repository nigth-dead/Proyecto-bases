/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 13_spd_customer.sql
Equipo: PENDIENTE

TODO: Eliminar en Sales.Customer: implementar spd_customer con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: PENDIENTE
Parámetros y resultados esperados: PENDIENTE
Evidencia de ejecución: PENDIENTE

Este archivo contiene únicamente comentarios; no modifica la base.
*/
Precondiciones:
- Base AdventureWorks2014 restaurada y limpia (fase 01).
- Cliente existente en Sales.Customer.

Parametros y resultados esperados:
- @Estado 200 si se elimino el cliente,
  400 si el cliente no existe o si tiene ventas en Sales.SalesOrderHeader,
  500 si ocurre un error interno.
- BAJA FISICA, no logica: Sales.Customer no tiene columna
  DiscontinuedDate ni equivalente (a diferencia de Production.Product).
  Por eso se hace DELETE, solo si no tiene pedidos.

Evidencia de ejecucion: 03_programacion_tsql\Evidencia_SP_Customer\spd_Customer.png
*/

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE Sales.spd_customer
    @CustomerID INT,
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

    IF EXISTS (SELECT 1 FROM Sales.SalesOrderHeader WHERE CustomerID = @CustomerID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El cliente no se puede eliminar porque tiene ventas registradas.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM Sales.Customer
        WHERE CustomerID = @CustomerID;

        COMMIT TRANSACTION;

        SET @Estado = 200;
        SET @Mensaje = N'Cliente eliminado correctamente.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
GO
