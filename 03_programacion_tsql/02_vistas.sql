/*
Proyecto integrador ABD — PLANTILLA SIN IMPLEMENTACIÓN
Archivo: 02_vistas.sql
Equipo: PENDIENTE

TODO: Implementar vw_EmpleadosDepartamento, vw_DirectorioPersonasFinanzas y vw_ClientesTerritorios. Usar nombres calificados y columnas explícitas; justificar JOINs, cardinalidad y optimización. Revisar historial de departamentos y multiplicidad de contactos. No publicar datos financieros reales en evidencias.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01)
Parámetros y resultados esperados: Muestra BusninessEntityID, Nombre, Apellido, Puesto, Fecha de contratación, Departamento, Grupo y Turno en elque se encuentra el trabajador
Evidencia de ejecución: 03_programacion_tsql\Evidencia_Vistas\vw_Empleados.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/

CREATE OR ALTER VIEW dbo.vw_EmpleadosDepartamento
AS
SELECT
    e.BusinessEntityID AS Id,
    p.FirstName AS Nombre,
    p.LastName AS Apellido,
    e.JobTitle AS Puesto,
    e.HireDate AS FechaContratacion,
    d.Name AS Departamento,
    d.GroupName AS Grupo,
    s.Name AS Turno
FROM HumanResources.Employee AS e
INNER JOIN Person.Person AS p
    ON p.BusinessEntityID = e.BusinessEntityID
INNER JOIN HumanResources.EmployeeDepartmentHistory AS h
    ON h.BusinessEntityID = e.BusinessEntityID
    AND h.EndDate IS NULL
INNER JOIN HumanResources.Department AS d
    ON d.DepartmentID = h.DepartmentID
INNER JOIN HumanResources.Shift AS s
    ON s.ShiftID = h.ShiftID;





/*-------------------------------------------------------------

VISTA vw_DirectorioPersonasFinanzas

---------------------------------------------------------------*/

GO

CREATE OR ALTER VIEW dbo.vw_DirectorioPersonasFinanzas
AS
SELECT
    p.BusinessEntityID AS Id,
    p.FirstName AS Nombre,
    p.LastName AS Apellido,
    ISNULL(ea.EmailAddress, N'Sin correo') AS Correo,
    ISNULL(pp.PhoneNumber, N'Sin telefono') AS Telefono,
    ISNULL(pnt.Name, N'Sin telefono') AS TipoTelefono,
    ISNULL(cc.CardType, N'Sin tarjeta') AS TipoTarjeta,
    ISNULL(RIGHT(cc.CardNumber, 4), N'Sin tarjeta') AS UltimosDigitosTarjeta,
    cc.ExpMonth AS MesVencimiento,
    cc.ExpYear AS AnioVencimiento
FROM Person.Person AS p
LEFT JOIN Person.EmailAddress AS ea
    ON ea.BusinessEntityID = p.BusinessEntityID
LEFT JOIN Person.PersonPhone AS pp
    ON pp.BusinessEntityID = p.BusinessEntityID
LEFT JOIN Person.PhoneNumberType AS pnt
    ON pnt.PhoneNumberTypeID = pp.PhoneNumberTypeID
LEFT JOIN Sales.PersonCreditCard AS pcc
    ON pcc.BusinessEntityID = p.BusinessEntityID
LEFT JOIN Sales.CreditCard AS cc
    ON cc.CreditCardID = pcc.CreditCardID;
GO