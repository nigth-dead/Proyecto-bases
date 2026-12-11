/*
Proyecto integrador ABD
Archivo: 02_vistas.sql
Equipo: Equipo 1

Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Parametros y resultados esperados:
- vw_EmpleadosDepartamento muestra Id, Nombre, Apellido, Puesto, FechaContratacion, Departamento, Grupo y Turno del trabajador, solo con su departamento actual (EndDate IS NULL en EmployeeDepartmentHistory).
- vw_DirectorioPersonasFinanzas muestra Id, Nombre, Apellido, Correo, Telefono, TipoTelefono, TipoTarjeta, UltimosDigitosTarjeta, MesVencimiento y AnioVencimiento de las personas, con LEFT JOIN para que salgan aunque no tengan correo, telefono o tarjeta; de la tarjeta solo se muestran los ultimos 4 digitos.
- vw_ClientesTerritorios muestra los clientes vinculados con sus respectivos territorios y regiones asignadas.
Evidencia de ejecucion: 03_programacion_tsql\Evidencia_Vistas\vw_Empleados.png, 03_programacion_tsql\Evidencia_Vistas\vw_DirectorioPersonasFinanzas.png, 03_programacion_tsql\Evidencia_Vistas\vw_ClientesTerritorios.png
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