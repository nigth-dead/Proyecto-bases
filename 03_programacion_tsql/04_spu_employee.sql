/*
Proyecto integrador ABD
Archivo: 04_spu_employee.sql
Equipo: Equipo 1

TODO: Actualizar en HumanResources.Employee: implementar spu_employee con esquema explícito. Validar campos, duplicados, existencia y claves foráneas; documentar dependencias y asegurar atomicidad. Usar @Estado y @Mensaje OUTPUT (200/400/500), TRY/CATCH, transacciones, COMMIT/ROLLBACK y ERROR_MESSAGE según el enunciado. Definir parámetros y contrato; probar casos válidos, inválidos y errores controlados.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01), empleado existente en HumanResources.Employee, conexion con permisos de escritura (sa o db_owner).
Parámetros y resultados esperados: @Estado 200 si se actualizo el empleado, 400 si el empleado no existe o si un valor enviado no pasa la validacion (campo vacio, fecha invalida, valor duplicado de otro empleado), 500 si ocurre un error
Evidencia de ejecución: 03_programacion_tsql\Evidencia_SP_Employee\spu_Employee.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/
USE AdventureWorks2014;
GO

CREATE OR ALTER PROCEDURE HumanResources.spu_employee
    @BusinessEntityID INT,
    @FirstName NVARCHAR(50) = NULL,
    @MiddleName NVARCHAR(50) = NULL,
    @LastName NVARCHAR(50) = NULL,
    @NationalIDNumber NVARCHAR(15) = NULL,
    @LoginID NVARCHAR(256) = NULL,
    @JobTitle NVARCHAR(50) = NULL,
    @BirthDate DATE = NULL,
    @MaritalStatus NCHAR(1) = NULL,
    @Gender NCHAR(1) = NULL,
    @HireDate DATE = NULL,
    @OrganizationNode hierarchyid = NULL,
    @SalariedFlag BIT = NULL,
    @VacationHours SMALLINT = NULL,
    @SickLeaveHours SMALLINT = NULL,
    @CurrentFlag BIT = NULL,
    @Estado INT OUTPUT,
    @Mensaje NVARCHAR(4000) OUTPUT
AS
BEGIN
    -- Existencia
    IF @BusinessEntityID IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El BusinessEntityID es obligatorio.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM HumanResources.Employee WHERE BusinessEntityID = @BusinessEntityID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El empleado no existe.';
        RETURN;
    END;

    -- Fechas actuales para validar los valores efectivos
    DECLARE @BirthDateActual DATE;
    DECLARE @HireDateActual DATE;
    SELECT @BirthDateActual = BirthDate, @HireDateActual = HireDate
    FROM HumanResources.Employee
    WHERE BusinessEntityID = @BusinessEntityID;

    DECLARE @BirthDateEf DATE = ISNULL(@BirthDate, @BirthDateActual);
    DECLARE @HireDateEf DATE = ISNULL(@HireDate, @HireDateActual);

    -- Validaciones (400). Solo se validan los valores enviados.
    IF @FirstName IS NOT NULL AND NULLIF(LTRIM(RTRIM(@FirstName)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El nombre no puede quedar vacio.';
        RETURN;
    END;

    IF @LastName IS NOT NULL AND NULLIF(LTRIM(RTRIM(@LastName)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El apellido no puede quedar vacio.';
        RETURN;
    END;

    IF @NationalIDNumber IS NOT NULL AND NULLIF(LTRIM(RTRIM(@NationalIDNumber)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El numero nacional de empleado no puede quedar vacio.';
        RETURN;
    END;

    IF @LoginID IS NOT NULL AND NULLIF(LTRIM(RTRIM(@LoginID)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El LoginID no puede quedar vacio.';
        RETURN;
    END;

    IF @JobTitle IS NOT NULL AND NULLIF(LTRIM(RTRIM(@JobTitle)), N'') IS NULL
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El puesto no puede quedar vacio.';
        RETURN;
    END;

    IF @BirthDateEf > GETDATE()
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de nacimiento no puede ser futura.';
        RETURN;
    END;

    IF @HireDateEf > GETDATE()
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de contratacion no puede ser futura.';
        RETURN;
    END;

    IF @HireDateEf < @BirthDateEf
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'La fecha de contratacion no puede ser anterior a la fecha de nacimiento.';
        RETURN;
    END;

    IF @MaritalStatus IS NOT NULL AND @MaritalStatus NOT IN (N'S', N'M')
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El estado civil debe ser S (soltero) o M (casado).';
        RETURN;
    END;

    IF @Gender IS NOT NULL AND @Gender NOT IN (N'M', N'F')
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'El genero debe ser M (masculino) o F (femenino).';
        RETURN;
    END;

    IF @NationalIDNumber IS NOT NULL
       AND EXISTS (SELECT 1 FROM HumanResources.Employee
                   WHERE NationalIDNumber = @NationalIDNumber
                     AND BusinessEntityID <> @BusinessEntityID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe otro empleado con ese numero nacional.';
        RETURN;
    END;

    IF @LoginID IS NOT NULL
       AND EXISTS (SELECT 1 FROM HumanResources.Employee
                   WHERE LoginID = @LoginID
                     AND BusinessEntityID <> @BusinessEntityID)
    BEGIN
        SET @Estado = 400;
        SET @Mensaje = N'Ya existe otro empleado con ese LoginID.';
        RETURN;
    END;

    -- Actualizacion en transaccion: Person y Employee
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE Person.Person
        SET FirstName = ISNULL(@FirstName, FirstName),
            MiddleName = ISNULL(@MiddleName, MiddleName),
            LastName = ISNULL(@LastName, LastName),
            ModifiedDate = GETDATE()
        WHERE BusinessEntityID = @BusinessEntityID;

        UPDATE HumanResources.Employee
        SET NationalIDNumber = ISNULL(@NationalIDNumber, NationalIDNumber),
            LoginID = ISNULL(@LoginID, LoginID),
            JobTitle = ISNULL(@JobTitle, JobTitle),
            BirthDate = ISNULL(@BirthDate, BirthDate),
            MaritalStatus = ISNULL(@MaritalStatus, MaritalStatus),
            Gender = ISNULL(@Gender, Gender),
            HireDate = ISNULL(@HireDate, HireDate),
            OrganizationNode = ISNULL(@OrganizationNode, OrganizationNode),
            SalariedFlag = ISNULL(@SalariedFlag, SalariedFlag),
            VacationHours = ISNULL(@VacationHours, VacationHours),
            SickLeaveHours = ISNULL(@SickLeaveHours, SickLeaveHours),
            CurrentFlag = ISNULL(@CurrentFlag, CurrentFlag),
            ModifiedDate = GETDATE()
        WHERE BusinessEntityID = @BusinessEntityID;

        COMMIT TRANSACTION;

        SET @Estado = 200;
        SET @Mensaje = N'Empleado actualizado correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;

        SET @Estado = 500;
        SET @Mensaje = N'Error interno: ' + ERROR_MESSAGE();
    END CATCH;
END;
