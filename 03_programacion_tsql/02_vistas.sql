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