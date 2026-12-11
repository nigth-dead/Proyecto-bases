/*
Proyecto integrador ABD
Archivo: 05_spd_employee.sql
Equipo: Equipo 1

TODO: Eliminar en HumanResources.Employee: implementar spd_employee con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01), empleado existente y activo en HumanResources.Employee, conexion con permisos de escritura (sa o db_owner).
Parámetros y resultados esperados:@Estado 200 si se dio de baja al empleado, 400 si el empleado no existe o si ya estaba dado de baja, 500 si ocurre un error
Evidencia de ejecución: 03_programacion_tsql\Evidencia_SP_Employee\spd_Employee.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/
USE AdventureWorks2014;
GO

CREATE OR ALTER PROCEDURE HumanResources.spd_employee
    @BusinessEntityID INT,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    -- Verifica existencia y estado actual del empleado
    IF @BusinessEntityID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El BusinessEntityID es obligatorio.';
        RETURN;
    END;

    DECLARE @CurrentFlagActual BIT;
    SELECT @CurrentFlagActual = CurrentFlag
    FROM HumanResources.Employee
    WHERE BusinessEntityID = @BusinessEntityID;

    IF @CurrentFlagActual IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El empleado no existe.';
        RETURN;
    END;

    IF @CurrentFlagActual = 0
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El empleado ya esta dado de baja.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE HumanResources.Employee
        SET CurrentFlag = 0,
            ModifiedDate = GETDATE()
        WHERE BusinessEntityID = @BusinessEntityID;
        COMMIT TRANSACTION;
        SET @Estado = 200;
        SET @Mensaje = N'Empleado dado de baja correctamente.';
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION;
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
