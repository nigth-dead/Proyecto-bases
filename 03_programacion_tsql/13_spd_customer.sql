/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/13_spd_customer.sql
Equipo: Equipo 1


Eliminar en Sales.Customer: implementar spd_customer.
Eliminacion fisica (DELETE). Sales.Customer no tiene
DiscontinuedDate, por eso no es baja logica.
Valida que el cliente exista y que no tenga pedidos
en Sales.SalesOrderHeader.
Usa @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH,
transacciones y COMMIT/ROLLBACK.

Precondiciones: Base AdventureWorks2014 restaurada y limpia.

Evidencia: 03_programacion_tsql\Evidencia_SP_Customer\spd_Customer.png
*/
USE AdventureWorks2014;
GO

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
