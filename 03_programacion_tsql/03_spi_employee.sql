/*
Proyecto integrador ABD
Archivo: 03_spi_employee.sql
Equipo: Equipo 1

TODO: Insertar en HumanResources.Employee: implementar spi_employee con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Devolver el identificador nuevo mediante OUTPUT; revisar cómo lo genera el modelo. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01), conexion con permisos de escritura (sa o db_owner).
Parámetros y resultados esperados:@Estado 200 si se creo el empleado (@NuevoId con el BusinessEntityID nuevo), 400 si falla una validacion (campo obligatorio vacio, fecha invalida o dato duplicado), 500 si ocurre un error del servidor.
Evidencia de ejecución: 03_programacion_tsql\Evidencia_SP_Employee\spi_Employee.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/
USE AdventureWorks2014;
GO

CREATE OR ALTER PROCEDURE HumanResources.spi_employee
    @FirstName NVARCHAR(50),
    @MiddleName NVARCHAR(50) = NULL,
    @LastName NVARCHAR(50),
    @NationalIDNumber NVARCHAR(15),
    @LoginID NVARCHAR(256),
    @JobTitle NVARCHAR(50),
    @BirthDate DATE,
    @MaritalStatus NCHAR(1),
    @Gender NCHAR(1),
    @HireDate DATE,
    @OrganizationNode hierarchyid = NULL,
    @SalariedFlag BIT = 1,
    @VacationHours SMALLINT = 0,
    @SickLeaveHours SMALLINT = 0,
    @NuevoId INT OUTPUT,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    IF @FirstName IS NULL OR @FirstName = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El nombre es obligatorio.';
        RETURN;
    END

    IF @LastName IS NULL OR @LastName = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El apellido es obligatorio.';
        RETURN;
    END

    IF @NationalIDNumber IS NULL OR @NationalIDNumber = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El numero nacional de empleado es obligatorio.';
        RETURN;
    END

    IF @LoginID IS NULL OR @LoginID = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El LoginID es obligatorio.';
        RETURN;
    END

    IF @JobTitle IS NULL OR @JobTitle = ''
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El puesto es obligatorio.';
        RETURN;
    END

    IF @BirthDate IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'La fecha de nacimiento es obligatoria.';
        RETURN;
    END

    IF @HireDate IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'La fecha de contratacion es obligatoria.';
        RETURN;
    END

    IF @BirthDate > GETDATE()
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'La fecha de nacimiento no puede ser futura.';
        RETURN;
    END

    IF @HireDate > GETDATE()
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'La fecha de contratacion no puede ser futura.';
        RETURN;
    END

    IF @HireDate < @BirthDate
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'La fecha de contratacion no puede ser anterior a la fecha de nacimiento.';
        RETURN;
    END

    IF @MaritalStatus IS NULL OR @MaritalStatus NOT IN (N'S', N'M')
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El estado civil debe ser S (soltero) o M (casado).';
        RETURN;
    END

    IF @Gender IS NULL OR @Gender NOT IN (N'M', N'F')
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'El genero debe ser M (masculino) o F (femenino).';
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM HumanResources.Employee WHERE NationalIDNumber = @NationalIDNumber)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'Ya existe un empleado con ese numero nacional.';
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM HumanResources.Employee WHERE LoginID = @LoginID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = 'Ya existe un empleado con ese LoginID.';
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION
        INSERT INTO Person.BusinessEntity DEFAULT VALUES;
        SET @NuevoId = SCOPE_IDENTITY();

        INSERT INTO Person.Person
            (BusinessEntityID, PersonType, NameStyle, FirstName, MiddleName, LastName, EmailPromotion)
        VALUES
            (@NuevoId, N'EM', 0, @FirstName, @MiddleName, @LastName, 0);

        INSERT INTO HumanResources.Employee
            (BusinessEntityID, NationalIDNumber, LoginID, JobTitle, BirthDate,
             MaritalStatus, Gender, HireDate, OrganizationNode, SalariedFlag,
             VacationHours, SickLeaveHours, CurrentFlag)
        VALUES
            (@NuevoId, @NationalIDNumber, @LoginID, @JobTitle, @BirthDate,
             @MaritalStatus, @Gender, @HireDate, @OrganizationNode,
             @SalariedFlag, @VacationHours, @SickLeaveHours, 1);

        COMMIT TRANSACTION
        SET @Estado = 200;
        SET @Mensaje = 'Empleado creado correctamente.';
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION
        SET @NuevoId = NULL;
        SET @Estado = 500;
        SET @Mensaje = ERROR_MESSAGE();
    END CATCH
END