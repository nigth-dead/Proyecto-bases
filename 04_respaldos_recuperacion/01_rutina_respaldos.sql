/*
Proyecto integrador ABD
Archivo: 04_respaldos_recuperacion/01_rutina_respaldos.sql
Equipo: PENDIENTE

Fase 5 - Respaldos y recuperacion (4 puntos).

Que hace este archivo:
  - Pone AdventureWorks2014 en modelo de recuperacion FULL (una sola vez,
    con sa o usr_admin_abd; en las siguientes corridas ya esta en FULL y
    ese paso se salta, asi la rutina la puede correr usr_backup).
  - Genera UN respaldo por ejecucion, segun @TipoRespaldo:
        FULL  -> AdventureWorks2014_FULL_yyyymmdd_hhmmss.bak
        DIFF  -> AdventureWorks2014_DIFF_yyyymmdd_hhmmss.bak (diferencial)
        LOG   -> AdventureWorks2014_LOG_yyyymmdd_hhmmss.trn  (log de transacciones)
  - Verifica el archivo recien creado con RESTORE VERIFYONLY y
    RESTORE HEADERONLY, y muestra el historial de respaldos en msdb.

Rutas (las mismas que 01_restauracion/01_restore_adventureworks.sql):
  - Respaldos: /var/opt/mssql/backups/  (ruta DENTRO del contenedor / servidor SQL,
    no del equipo cliente; el volumen debe ser persistente).
  - Datos:    /var/opt/mssql/data/

Permisos (segun 02_seguridad_usuarios/01_logins_y_roles.sql):
  - Cambiar el modelo de recuperacion: sa o usr_admin_abd (db_owner).
    usr_backup NO puede hacerlo.
  - BACKUP DATABASE / BACKUP LOG: usr_backup (db_backupoperator).
    Ya esta probado en 05_notebooks/04_pruebas_permisos.ipynb:
    "BACKUP DATABASE successfully processed 24394 pages".
  - RESTORE (recuperacion): sa o usr_admin_abd. usr_backup NO restaura;
    por eso el simulacro esta en 05_notebooks/03_simulacro_restauracion.ipynb
    y se corre como administrador, restaurando a una base SEPARADA.

Periodicidad propuesta (documentar la definitiva en el reporte final):
  - FULL: 1 vez por semana (p. ej. domingo 02:00).
  - DIFF: 1 vez al dia, de lunes a sabado, 02:00.
  - LOG:  cada 1 hora en horario de trabajo, y siempre antes de un
    cambio mayor. Sin un FULL previo no hay cadena de logs que valga.
  - Programador: SQL Server Agent (un job, un paso por tipo, cambiando
    @TipoRespaldo). Si la instancia no tiene Agent, correr el script
    manualmente o con sqlcmd en el horario acordado.
  - Retencion: NO se borra nada en este script. Conservar al menos el
    ultimo FULL + sus DIFF + sus LOG hasta el siguiente FULL. Borrar
    a mano solo despues de verificar la cadena completa.

Orden de ejecucion para levantar la cadena desde cero:
  1. Correr este script una vez como sa / usr_admin_abd con @TipoRespaldo = 'FULL'.
     (Pone el modelo en FULL y toma el FULL base; sin el, BACKUP LOG falla.)
  2. A partir de ahi, correrlo como usr_backup con 'DIFF' o 'LOG' segun el horario.
  3. Antes del simulacro STOPAT, tomar un FULL y un LOG frescos.

Precondiciones: AdventureWorks2014 restaurada y limpia (fase 01),
fase 02 aplicada, carpeta /var/opt/mssql/backups/ existente y escribible
por el servicio de SQL Server.

Evidencia de ejecucion: 05_notebooks/03_simulacro_restauracion.ipynb
(cadena FULL -> LOG -> incidente -> LOG -> STOPAT) y el historial de
msdb que imprime este script al final. Guardar captura del mensaje
"BACKUP DATABASE/LOG successfully processed" y de RESTORE VERIFYONLY.

NOTA: RESTORE VERIFYONLY comprueba que el medio se puede leer y que el
respaldo esta completo; NO garantiza al 100% que el restore va a
funcionar. La unica prueba real es el simulacro del notebook 03.
*/

USE master;
GO

SET NOCOUNT ON;

-- ============================================================
-- 0. La base debe existir
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = N'AdventureWorks2014')
BEGIN
    RAISERROR (N'La base AdventureWorks2014 no existe. Aplicar primero 01_restauracion/01_restore_adventureworks.sql.', 16, 1);
    RETURN;
END;
GO

-- ============================================================
-- 1. Modelo de recuperacion FULL (solo la primera vez)
--    Correr esta seccion como sa o usr_admin_abd. En las
--    siguientes corridas el modelo ya es FULL y no se toca,
--    asi usr_backup puede ejecutar el resto del script.
-- ============================================================
DECLARE @ModeloActual NVARCHAR(20);

SELECT @ModeloActual = recovery_model_desc
FROM sys.databases
WHERE name = N'AdventureWorks2014';

IF @ModeloActual <> N'FULL'
BEGIN
    PRINT N'Modelo actual: ' + @ModeloActual + N'. Cambiando a FULL...';
    ALTER DATABASE AdventureWorks2014 SET RECOVERY FULL;
    PRINT N'Modelo de recuperacion cambiado a FULL. Hay que tomar un FULL nuevo para iniciar la cadena de logs.';
END;
ELSE
BEGIN
    PRINT N'Modelo de recuperacion: FULL (ya estaba asi).';
END;
GO

-- ============================================================
-- 2. Parametros de la rutina
--    CAMBIAR SOLO @TipoRespaldo en cada ejecucion:
--      N'FULL'  respaldo completo (.bak)
--      N'DIFF'  respaldo diferencial (.bak, solo cambios desde el ultimo FULL)
--      N'LOG'   respaldo del log de transacciones (.trn)
-- ============================================================
DECLARE @TipoRespaldo NVARCHAR(10) = N'FULL';
DECLARE @RutaRespaldo NVARCHAR(260) = N'/var/opt/mssql/backups/';
DECLARE @FechaHora NVARCHAR(15) = FORMAT(GETDATE(), 'yyyyMMdd_HHmmss');

DECLARE @ArchivoFull NVARCHAR(400) = @RutaRespaldo + N'AdventureWorks2014_FULL_' + @FechaHora + N'.bak';
DECLARE @ArchivoDiff NVARCHAR(400) = @RutaRespaldo + N'AdventureWorks2014_DIFF_' + @FechaHora + N'.bak';
DECLARE @ArchivoLog  NVARCHAR(400) = @RutaRespaldo + N'AdventureWorks2014_LOG_'  + @FechaHora + N'.trn';
DECLARE @ArchivoRespaldo NVARCHAR(400);

SET @ArchivoRespaldo =
    CASE @TipoRespaldo
        WHEN N'FULL' THEN @ArchivoFull
        WHEN N'DIFF' THEN @ArchivoDiff
        WHEN N'LOG'  THEN @ArchivoLog
        ELSE NULL
    END;

IF @ArchivoRespaldo IS NULL
BEGIN
    RAISERROR (N'@TipoRespaldo debe ser FULL, DIFF o LOG.', 16, 1);
    RETURN;
END;

-- Un DIFF o un LOG sin un FULL previo no sirve para recuperar.
-- Esta consulta solo avisa; el BACKUP igual se ejecuta si ya hay cadena.
IF @TipoRespaldo IN (N'DIFF', N'LOG')
   AND NOT EXISTS (
       SELECT 1 FROM msdb.dbo.backupset
       WHERE database_name = N'AdventureWorks2014' AND type = 'D'
   )
BEGIN
    PRINT N'ADVERTENCIA: no hay ningun respaldo FULL registrado en msdb para AdventureWorks2014. Tomar un FULL antes de usar DIFF o LOG.';
END;

-- BACKUP LOG exige modelo FULL (si la seccion 1 no lo puso, aqui se frena).
IF @TipoRespaldo = N'LOG'
   AND (SELECT recovery_model_desc FROM sys.databases WHERE name = N'AdventureWorks2014') <> N'FULL'
BEGIN
    RAISERROR (N'BACKUP LOG exige modelo de recuperacion FULL. Correr primero la seccion 1 como sa o usr_admin_abd y tomar un FULL.', 16, 1);
    RETURN;
END;

-- ============================================================
-- 3. Respaldo (uno por ejecucion, segun @TipoRespaldo)
--    INIT: el archivo es nuevo en cada corrida (lleva fecha y hora),
--    asi que no se mezcla con respaldos anteriores.
--    COMPRESSION + CHECKSUM + STATS: menos espacio, deteccion de
--    corrupcion y progreso visible.
-- ============================================================
IF @TipoRespaldo = N'FULL'
BEGIN
    PRINT N'Generando respaldo FULL: ' + @ArchivoFull;
    BACKUP DATABASE AdventureWorks2014
    TO DISK = @ArchivoFull
    WITH INIT, COMPRESSION, CHECKSUM, STATS = 10,
         NAME = N'AdventureWorks2014 - FULL',
         DESCRIPTION = N'Respaldo completo semanal / base de la cadena de logs.';
END;

IF @TipoRespaldo = N'DIFF'
BEGIN
    PRINT N'Generando respaldo DIFERENCIAL: ' + @ArchivoDiff;
    BACKUP DATABASE AdventureWorks2014
    TO DISK = @ArchivoDiff
    WITH DIFFERENTIAL, INIT, COMPRESSION, CHECKSUM, STATS = 10,
         NAME = N'AdventureWorks2014 - DIFF',
         DESCRIPTION = N'Respaldo diferencial: cambios desde el ultimo FULL.';
END;

IF @TipoRespaldo = N'LOG'
BEGIN
    PRINT N'Generando respaldo de LOG: ' + @ArchivoLog;
    BACKUP LOG AdventureWorks2014
    TO DISK = @ArchivoLog
    WITH INIT, COMPRESSION, CHECKSUM, STATS = 10,
         NAME = N'AdventureWorks2014 - LOG',
         DESCRIPTION = N'Respaldo del log de transacciones.';
END;

PRINT N'Respaldo generado: ' + @ArchivoRespaldo;

-- ============================================================
-- 4. Verificacion del archivo recien creado
-- ============================================================
PRINT N'Verificando el respaldo (RESTORE VERIFYONLY)...';
RESTORE VERIFYONLY FROM DISK = @ArchivoRespaldo;
PRINT N'RESTORE VERIFYONLY: OK.';

RESTORE HEADERONLY FROM DISK = @ArchivoRespaldo;
GO

-- ============================================================
-- 5. Historial de la cadena (msdb) y estado del modelo
--    Tipo en backupset: D = FULL, I = DIFF, L = LOG.
-- ============================================================
USE master;
GO

SELECT name AS base, recovery_model_desc AS modelo_recuperacion
FROM sys.databases
WHERE name = N'AdventureWorks2014';
GO

SELECT TOP 10
    bs.backup_start_date AS inicio_respaldo,
    bs.backup_finish_date AS fin_respaldo,
    CASE bs.type WHEN 'D' THEN 'FULL' WHEN 'I' THEN 'DIFF' WHEN 'L' THEN 'LOG' ELSE bs.type END AS tipo,
    bmf.physical_device_name AS archivo,
    bs.backup_size / 1024 / 1024 AS tamano_MB
FROM msdb.dbo.backupset AS bs
INNER JOIN msdb.dbo.backupmediafamily AS bmf
    ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'AdventureWorks2014'
ORDER BY bs.backup_start_date DESC;
GO
