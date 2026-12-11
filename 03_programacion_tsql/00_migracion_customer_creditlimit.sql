/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/00_migracion_customer_creditlimit.sql
Equipo: Equipo 1


MIGRACION - Sales.Customer.CreditLimit
----------------------------------------

Sales.Customer en AdventureWorks2014 NO tiene columna CreditLimit, y
FirstName / MiddleName viven en Person.Person via PersonID.
El enunciado pide que sps_customer devuelva Id, FirstName, MiddleName,
AccountNumber, CreditLimit y el estatus de credito con
dbo.fn_EvaluarCredito (umbral $7,500).

Por eso se agrega la columna aqui, antes de crear los SPs 11-14:
  ALTER TABLE Sales.Customer ADD CreditLimit MONEY NULL;

- MONEY NULL: los clientes que ya existian quedan con CreditLimit NULL,
  y fn_EvaluarCredito(NULL) devuelve NULL, segun su contrato.
  No se inventa un limite para los clientes historicos.
- Los SPs nuevos reciben @CreditLimit como parametro y lo guardan.
- Correr este archivo UNA sola vez, antes de los archivos 11-14.
  Es idempotente: si la columna ya existe, no hace nada.
- No toca ninguna otra tabla ni columna.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01),
conexion con permisos de escritura (sa o db_owner).
*/

USE AdventureWorks2014;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'Sales.Customer')
      AND name = N'CreditLimit'
)
BEGIN
    ALTER TABLE Sales.Customer ADD CreditLimit MONEY NULL;
    PRINT N'Columna Sales.Customer.CreditLimit agregada (MONEY NULL).';
END;
ELSE
BEGIN
    PRINT N'La columna Sales.Customer.CreditLimit ya existe. No se hizo nada.';
END;
GO

SELECT
    c.name AS Columna,
    TYPE_NAME(c.user_type_id) AS Tipo,
    c.is_nullable AS PermiteNull
FROM sys.columns AS c
WHERE c.object_id = OBJECT_ID(N'Sales.Customer')
  AND c.name = N'CreditLimit';
GO
