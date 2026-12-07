/*
Proyecto integrador ABD
Archivo: 02_limpieza_objetos.sql
Equipo: PENDIENTE

Elimina con SQL dinámico los 10 procedimientos almacenados predeterminados
que trae AdventureWorks2014, dejando la base limpia para la arquitectura
del equipo. Si el script se vuelve a correr después de crear los SPs del equipo, NO
los toca.

Precondiciones: SQL Server 2022 en Docker en ejecución. Base
AdventureWorks2014 ya restaurada. Conexión con permisos sysadmin (sa) o db_owner sobre AdventureWorks2014.
Parámetros y resultados esperados: elimina los 10 SPs predeterminados.
SELECT COUNT(*) FROM sys.procedures devuelve 0 al final, solo si 
no se han creado otros procedimientos, de lo contrario da el numero de procedimientos creados.
Evidencia de ejecución: evidencia/05-limpieza-antes.png,
evidencia/06-limpieza-mensajes.png, evidencia/07-limpieza-despues.png
*/

USE AdventureWorks2014;
GO

-- Confirmar que corre en AdventureWorks2014.
IF DB_NAME() <> N'AdventureWorks2014'
BEGIN
    RAISERROR (N'Este script solo debe ejecutarse en la base AdventureWorks2014.', 16, 1);
    RETURN;
END
GO

-- 1. Inventariar los SPs predeterminados antes de borrarlos
SELECT SCHEMA_NAME(schema_id) AS esquema, name AS procedimiento
FROM sys.procedures
ORDER BY esquema, procedimiento;
GO

-- 2. Eliminar con SQL dinámico solo los 10 SPs predeterminados.
DECLARE @SPsPredeterminados TABLE (esquema SYSNAME, nombre SYSNAME);
INSERT INTO @SPsPredeterminados (esquema, nombre) VALUES
    (N'dbo',            N'uspGetBillOfMaterials'),
    (N'dbo',            N'uspGetEmployeeManagers'),
    (N'dbo',            N'uspGetManagerEmployees'),
    (N'dbo',            N'uspGetWhereUsedProductID'),
    (N'dbo',            N'uspLogError'),
    (N'dbo',            N'uspPrintError'),
    (N'dbo',            N'uspSearchCandidateResumes'),
    (N'HumanResources', N'uspUpdateEmployeeHireInfo'),
    (N'HumanResources', N'uspUpdateEmployeeLogin'),
    (N'HumanResources', N'uspUpdateEmployeePersonalInfo');

DECLARE @esquema SYSNAME, @nombre SYSNAME, @sql NVARCHAR(MAX);

DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
SELECT SCHEMA_NAME(p.schema_id), p.name
FROM sys.procedures AS p
INNER JOIN @SPsPredeterminados AS d
    ON d.esquema = SCHEMA_NAME(p.schema_id)
    AND d.nombre = p.name
ORDER BY SCHEMA_NAME(p.schema_id), p.name;

OPEN cur;
FETCH NEXT FROM cur INTO @esquema, @nombre;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'DROP PROCEDURE ' + QUOTENAME(@esquema) + N'.' + QUOTENAME(@nombre) + N';';
    PRINT N'Eliminando: ' + QUOTENAME(@esquema) + N'.' + QUOTENAME(@nombre);
    EXEC sp_executesql @sql;
    FETCH NEXT FROM cur INTO @esquema, @nombre;
END
CLOSE cur;
DEALLOCATE cur;
GO

-- 3. Verificar que no queden SPs
SELECT COUNT(*) AS procedimientos_restantes
FROM sys.procedures;
GO
SELECT SCHEMA_NAME(schema_id) AS esquema, name AS procedimiento
FROM sys.procedures
ORDER BY esquema, procedimiento;
GO