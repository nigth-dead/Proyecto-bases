/*
Proyecto integrador ABD
Archivo: 01_restore_adventureworks.sql
Equipo: PENDIENTE

Restaura la base AdventureWorks2014 desde el respaldo oficial y verifica
su integridad y contenido. No sobrescribe bases existentes: si
AdventureWorks2014 ya existe, el RESTORE fallará y hay que revisarlo antes.

Precondiciones: SQL Server 2022 en Docker en ejecución; archivo
AdventureWorks2014.bak en /var/opt/mssql/backups/; conexión con permisos
sysadmin (sa); la base AdventureWorks2014 no debe existir.

Parámetros y resultados esperados: restaura AdventureWorks2014; CHECKDB con
0 errores de asignación y 0 de consistencia; 6 esquemas con sus tablas.

Evidencia de ejecución: evidencia/01-restore-headeronly.png,
evidencia/02-restore-ok.png, evidencia/03-checkdb-sin-errores.png, 
evidencia/04-verificacion-tablas.png
*/

-- 1. Inspeccionar el respaldo
RESTORE HEADERONLY FROM DISK = '/var/opt/mssql/backups/AdventureWorks2014.bak';
RESTORE FILELISTONLY FROM DISK = '/var/opt/mssql/backups/AdventureWorks2014.bak';
GO

-- 2. Restaurar con MOVE
RESTORE DATABASE AdventureWorks2014
FROM DISK = '/var/opt/mssql/backups/AdventureWorks2014.bak'
WITH MOVE 'AdventureWorks2014_Data' TO '/var/opt/mssql/data/AdventureWorks2014.mdf',
    MOVE 'AdventureWorks2014_Log' TO '/var/opt/mssql/data/AdventureWorks2014_log.ldf',
    RECOVERY;
GO

-- 3. Verificar
USE master;
GO
DBCC CHECKDB('AdventureWorks2014') WITH TABLOCK;
GO
USE master;
GO
ALTER DATABASE AdventureWorks2014 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO
DBCC CHECKDB('AdventureWorks2014') WITH TABLOCK;
GO
ALTER DATABASE AdventureWorks2014 SET MULTI_USER;
GO
USE AdventureWorks2014;
GO
SELECT SCHEMA_NAME(schema_id) AS esquema, COUNT(*) AS tablas
FROM sys.tables GROUP BY SCHEMA_NAME(schema_id);
GO
SELECT TOP 3 * FROM HumanResources.Employee;
SELECT TOP 3 * FROM Production.Product;
SELECT TOP 3 * FROM Sales.Customer;
GO