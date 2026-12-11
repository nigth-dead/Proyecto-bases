/*
Proyecto integrador ABD
Archivo: 03_programacion_tsql/02_vistas.sql
Equipo: Equipo 1
Rol: Ingeniero de Programacion T-SQL y Respaldos (Kendar Strop, S24013382)

Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Migracion 00_migracion_customer_creditlimit.sql ya corrida
(Sales.Customer.CreditLimit existe) y dbo.fn_EvaluarCredito ya creada.

Parametros y resultados esperados:
- vw_EmpleadosDepartamento muestra Id, Nombre, Apellido, Puesto, FechaContratacion, Departamento, Grupo y Turno del trabajador, solo con su departamento actual (EndDate IS NULL en EmployeeDepartmentHistory).
- vw_DirectorioPersonasFinanzas muestra Id, Nombre, Apellido, Correo, Telefono, TipoTelefono, TipoTarjeta, UltimosDigitosTarjeta, MesVencimiento y AnioVencimiento de las personas, con LEFT JOIN para que salgan aunque no tengan correo, telefono o tarjeta; de la tarjeta solo se muestran los ultimos 4 digitos.
- vw_ClientesTerritorios muestra los clientes vinculados con sus respectivos territorios y regiones asignadas: Id, AccountNumber, Nombre, Apellido, Tienda, Territorio, GrupoTerritorio, PaisRegion, CreditLimit y EstatusCredito (dbo.fn_EvaluarCredito, umbral $7,500).

Nota sobre QUOTED_IDENTIFIER: las vistas se crean con SET QUOTED_IDENTIFIER ON
y SET ANSI_NULLS ON en la sesion, antes de cada CREATE OR ALTER VIEW.
Sin eso, una vista o un SP creado con QUOTED_IDENTIFIER OFF falla despues
al insertar/actualizar tablas con indices (Msg 1934, como le paso a spi_product).

Evidencia de ejecucion: 03_programacion_tsql\Evidencia_Vistas\vw_Empleados.png, 03_programacion_tsql\Evidencia_Vistas\vw_DirectorioPersonasFinanzas.png, 03_programacion_tsql\Evidencia_Vistas\vw_ClientesTerritorios.png
*/

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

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
GO

/*-------------------------------------------------------------
VISTA vw_DirectorioPersonasFinanzas
---------------------------------------------------------------*/

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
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

/*-------------------------------------------------------------
VISTA vw_ClientesTerritorios
---------------------------------------------------------------*/

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER VIEW dbo.vw_ClientesTerritorios

AS

SELECT
    c.CustomerID AS Id,
    c.AccountNumber,
    p.FirstName AS Nombre,
    p.MiddleName,
    p.LastName AS Apellido,
    s.Name AS Tienda,
    t.Name AS Territorio,
    t.Group AS GrupoTerritorio,
    cr.Name AS PaisRegion,
    c.CreditLimit,
    dbo.fn_EvaluarCredito(c.CreditLimit) AS EstatusCredito

FROM Sales.Customer AS c

LEFT JOIN Person.Person AS p
    ON p.BusinessEntityID = c.PersonID

LEFT JOIN Sales.Store AS s
    ON s.BusinessEntityID = c.StoreID

INNER JOIN Sales.SalesTerritory AS t
    ON t.TerritoryID = c.TerritoryID

LEFT JOIN Person.CountryRegion AS cr
    ON cr.CountryRegionCode = t.CountryRegionCode;
GO
