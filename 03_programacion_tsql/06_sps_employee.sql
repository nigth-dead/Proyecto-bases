/*
Proyecto integrador ABD —
Archivo: 06_sps_employee.sql
Equipo: Equipo 1

TODO: Consultar en HumanResources.Employee: implementar sps_employee con esquema explícito. Permitir uno o todos mediante parámetros opcionales e ISNULL; invocar la UDF correspondiente y devolver las columnas solicitadas. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01), dbo.fn_CalcularEdad creada (archivo 01_funciones_escalares.sql), conexion con permisos de lectura (sa, db_owner o usr_humanresources).
Parámetros y resultados esperados: @Estado 200 con el resultado de la consulta, 400 si se pide un BusinessEntityID que no existe, 500 si ocurre un error interno. Sin Id devuelve todos los empleados
Evidencia de ejecución: 03_programacion_tsql\Evidencia_SP_Employee\sps_Employee.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/
USE AdventureWorks2014;
GO

CREATE OR ALTER PROCEDURE HumanResources.sps_employee
    @BusinessEntityID INT = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN

    IF @BusinessEntityID IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM HumanResources.Employee WHERE BusinessEntityID = @BusinessEntityID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El empleado no existe.';
        RETURN;
    END;

    BEGIN TRY
        SELECT e.BusinessEntityID AS Id,
               p.FirstName,
               p.MiddleName,
               e.JobTitle,
               e.BirthDate,
               e.MaritalStatus,
               e.Gender,
               dbo.fn_CalcularEdad(e.BirthDate) AS Edad
        FROM HumanResources.Employee AS e
        INNER JOIN Person.Person AS p ON p.BusinessEntityID = e.BusinessEntityID
        WHERE e.BusinessEntityID = ISNULL(@BusinessEntityID, e.BusinessEntityID)
        ORDER BY p.LastName, p.FirstName;

        SET @Estado = 200;
        SET @Mensaje = N'Consulta realizada correctamente.';
    END TRY
    BEGIN CATCH
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH;
END;
