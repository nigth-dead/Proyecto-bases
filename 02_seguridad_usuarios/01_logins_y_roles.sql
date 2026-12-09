/*
Proyecto integrador ABD
Archivo: 01_logins_y_roles.sql
Equipo: PENDIENTE (responsable de seguridad: Emmanuel)

Fase 2 - Seguridad, esquemas y administracion de usuarios (7 puntos).

Crea:
  - usr_admin_abd        -> db_owner (administrador)
  - usr_humanresources   -> rol_humanresources (CRUD + EXECUTE solo en HumanResources)
  - usr_production       -> rol_production     (CRUD + EXECUTE solo en Production)
  - usr_sales            -> rol_sales          (CRUD + EXECUTE solo en Sales)
  - usr_backup           -> db_backupoperator  (solo respaldos, sin acceso a tablas)

Cada rol de area tiene DENY VIEW DEFINITION sobre los esquemas ajenos
(incluidos Person, Purchasing y dbo) para ocultar metadatos.
Los permisos sobre vistas/funciones de dbo se otorgan solo si el objeto
ya existe, asi el script puede correrse antes o despues de la fase 03;
al final del proyecto se vuelve a correr y quedan completos.

CONTRASENAS: este archivo NO contiene contrasenas reales. Antes de
ejecutarlo, cada integrante reemplaza LOCALMENTE los valores CAMBIAR_...
por las contrasenas acordadas por el equipo (minimo 12 caracteres con
mayusculas, minusculas y numeros) y despues de ejecutarlo revierte el
archivo a los marcadores antes de hacer commit. Nunca subir contrasenas
reales a Git.

El script es idempotente: puede correrse varias veces sin tronar.
Si un login ya existe, no se le cambia la contrasena.

Precondiciones: AdventureWorks2014 restaurada y limpia (fase 01),
conexion con permisos sysadmin (sa) o db_owner.
Evidencia de ejecucion: 05_notebooks/04_pruebas_permisos.ipynb
*/

USE AdventureWorks2014;
GO

-- ============================================================
-- 0. Contrasenas locales (reemplazar solo en tu copia, no commitear)
-- ============================================================
DECLARE @PwdAdmin NVARCHAR(128) = N'CAMBIAR_ADMIN_12+';
DECLARE @PwdHR    NVARCHAR(128) = N'CAMBIAR_HR_12+';
DECLARE @PwdProd  NVARCHAR(128) = N'CAMBIAR_PROD_12+';
DECLARE @PwdSales NVARCHAR(128) = N'CAMBIAR_SALES_12+';
DECLARE @PwdBackup NVARCHAR(128) = N'CAMBIAR_BACKUP_12+';

-- Candado: no crear cuentas con los marcadores ni contrasenas debiles.
IF @PwdAdmin LIKE N'CAMBIAR%' OR @PwdHR LIKE N'CAMBIAR%'
   OR @PwdProd LIKE N'CAMBIAR%' OR @PwdSales LIKE N'CAMBIAR%'
   OR @PwdBackup LIKE N'CAMBIAR%'
BEGIN
    RAISERROR(N'Reemplaza localmente los marcadores CAMBIAR_... por las contrasenas del equipo antes de ejecutar. No subas las contrasenas reales a Git.', 16, 1);
    RETURN;
END;

IF LEN(@PwdAdmin) < 12 OR LEN(@PwdHR) < 12 OR LEN(@PwdProd) < 12
   OR LEN(@PwdSales) < 12 OR LEN(@PwdBackup) < 12
BEGIN
    RAISERROR(N'Todas las contrasenas deben tener minimo 12 caracteres, con mayusculas, minusculas y numeros.', 16, 1);
    RETURN;
END;

-- ============================================================
-- 1. Logins de servidor (solo si no existen)
-- ============================================================
DECLARE @sql NVARCHAR(MAX);

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'usr_admin_abd')
BEGIN
    SET @sql = N'CREATE LOGIN usr_admin_abd WITH PASSWORD = ' + QUOTENAME(@PwdAdmin, '''')
             + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = AdventureWorks2014;';
    EXEC sp_executesql @sql;
    PRINT 'Login creado: usr_admin_abd';
END;

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'usr_humanresources')
BEGIN
    SET @sql = N'CREATE LOGIN usr_humanresources WITH PASSWORD = ' + QUOTENAME(@PwdHR, '''')
             + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = AdventureWorks2014;';
    EXEC sp_executesql @sql;
    PRINT 'Login creado: usr_humanresources';
END;

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'usr_production')
BEGIN
    SET @sql = N'CREATE LOGIN usr_production WITH PASSWORD = ' + QUOTENAME(@PwdProd, '''')
             + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = AdventureWorks2014;';
    EXEC sp_executesql @sql;
    PRINT 'Login creado: usr_production';
END;

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'usr_sales')
BEGIN
    SET @sql = N'CREATE LOGIN usr_sales WITH PASSWORD = ' + QUOTENAME(@PwdSales, '''')
             + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = AdventureWorks2014;';
    EXEC sp_executesql @sql;
    PRINT 'Login creado: usr_sales';
END;

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'usr_backup')
BEGIN
    SET @sql = N'CREATE LOGIN usr_backup WITH PASSWORD = ' + QUOTENAME(@PwdBackup, '''')
             + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = AdventureWorks2014;';
    EXEC sp_executesql @sql;
    PRINT 'Login creado: usr_backup';
END;

-- ============================================================
-- 2. Usuarios de la base AdventureWorks2014
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'usr_admin_abd')
    CREATE USER usr_admin_abd FOR LOGIN usr_admin_abd;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'usr_humanresources')
    CREATE USER usr_humanresources FOR LOGIN usr_humanresources;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'usr_production')
    CREATE USER usr_production FOR LOGIN usr_production;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'usr_sales')
    CREATE USER usr_sales FOR LOGIN usr_sales;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'usr_backup')
    CREATE USER usr_backup FOR LOGIN usr_backup;

-- ============================================================
-- 3. Roles propios por area
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'rol_humanresources' AND type = 'R')
    CREATE ROLE rol_humanresources;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'rol_production' AND type = 'R')
    CREATE ROLE rol_production;

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'rol_sales' AND type = 'R')
    CREATE ROLE rol_sales;

-- ============================================================
-- 4. Membresias de rol
-- ============================================================
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'db_owner' AND m.name = N'usr_admin_abd')
    ALTER ROLE db_owner ADD MEMBER usr_admin_abd;

IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'rol_humanresources' AND m.name = N'usr_humanresources')
    ALTER ROLE rol_humanresources ADD MEMBER usr_humanresources;

IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'rol_production' AND m.name = N'usr_production')
    ALTER ROLE rol_production ADD MEMBER usr_production;

IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'rol    _sales' AND m.name = N'usr_sales')
    ALTER ROLE rol_sales ADD MEMBER usr_sales;

IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'db_backupoperator' AND m.name = N'usr_backup')
    ALTER ROLE db_backupoperator ADD MEMBER usr_backup;

-- ============================================================
-- 5. Permisos por esquema (privilegio minimo)
--    CRUD + EXECUTE solo en el esquema de cada area.
--    EXECUTE por esquema cubre los SPs que cree la fase 03.
-- ============================================================
GRANT CONNECT TO rol_humanresources;
GRANT CONNECT TO rol_production;
GRANT CONNECT TO rol_sales;
GRANT CONNECT TO usr_backup;

GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::HumanResources TO rol_humanresources;
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::Production     TO rol_production;
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::Sales          TO rol_sales;

-- Ocultamiento de metadatos de esquemas ajenos
DENY VIEW DEFINITION ON SCHEMA::Production     TO rol_humanresources;
DENY VIEW DEFINITION ON SCHEMA::Sales          TO rol_humanresources;
DENY VIEW DEFINITION ON SCHEMA::Person         TO rol_humanresources;
DENY VIEW DEFINITION ON SCHEMA::Purchasing     TO rol_humanresources;
DENY VIEW DEFINITION ON SCHEMA::dbo            TO rol_humanresources;

DENY VIEW DEFINITION ON SCHEMA::HumanResources TO rol_production;
DENY VIEW DEFINITION ON SCHEMA::Sales          TO rol_production;
DENY VIEW DEFINITION ON SCHEMA::Person         TO rol_production;
DENY VIEW DEFINITION ON SCHEMA::Purchasing     TO rol_production;
DENY VIEW DEFINITION ON SCHEMA::dbo            TO rol_production;

DENY VIEW DEFINITION ON SCHEMA::HumanResources TO rol_sales;
DENY VIEW DEFINITION ON SCHEMA::Production     TO rol_sales;
DENY VIEW DEFINITION ON SCHEMA::Person         TO rol_sales;
DENY VIEW DEFINITION ON SCHEMA::Purchasing     TO rol_sales;
DENY VIEW DEFINITION ON SCHEMA::dbo            TO rol_sales;

-- El operador de respaldos no lee ni escribe tablas de negocio
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::HumanResources TO usr_backup;
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Production     TO usr_backup;
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Sales          TO usr_backup;
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Person         TO usr_backup;
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Purchasing     TO usr_backup;
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo            TO usr_backup;

-- ============================================================
-- 6. Vistas y funciones de dbo (solo si ya existen, fase 03/04)
--    vw_DirectorioPersonasFinanzas no se otorga a ningun area:
--    trae datos financieros y queda solo para el administrador.
-- ============================================================
IF OBJECT_ID(N'dbo.vw_EmpleadosDepartamento', N'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_EmpleadosDepartamento TO rol_humanresources;

IF OBJECT_ID(N'dbo.vw_ClientesTerritorios', N'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_ClientesTerritorios TO rol_sales;

IF OBJECT_ID(N'dbo.fn_CalcularEdad', N'FN') IS NOT NULL
    GRANT EXECUTE ON dbo.fn_CalcularEdad TO rol_humanresources;

IF OBJECT_ID(N'dbo.fn_CalcularPrecioConIVA', N'FN') IS NOT NULL
    GRANT EXECUTE ON dbo.fn_CalcularPrecioConIVA TO rol_production;

IF OBJECT_ID(N'dbo.fn_EvaluarCredito', N'FN') IS NOT NULL
    GRANT EXECUTE ON dbo.fn_EvaluarCredito TO rol_sales;

PRINT 'Fase 2 aplicada: logins, usuarios, roles y permisos por esquema.';

GO

-- ============================================================
-- 7. Verificacion (evidencia para el notebook y el reporte)
-- ============================================================
SELECT name AS login, type_desc, is_disabled
FROM sys.server_principals
WHERE name LIKE N'usr_%'
ORDER BY name;

SELECT r.name AS rol, m.name AS miembro
FROM sys.database_role_members rm
JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
WHERE m.name LIKE N'usr_%'
ORDER BY rol, miembro;

SELECT pr.name AS principal,
       pe.state_desc AS estado,
       pe.permission_name AS permiso,
       SCHEMA_NAME(pe.major_id) AS esquema
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pr.principal_id = pe.grantee_principal_id
WHERE pe.class_desc = 'SCHEMA'
  AND (pr.name LIKE N'rol_%' OR pr.name = N'usr_backup')
ORDER BY principal, esquema, permiso;
GO
