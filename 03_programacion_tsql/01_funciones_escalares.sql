/*
Proyecto integrador ABD 
Proyecto integrador ABD
Archivo: 01_funciones_escalares.sql
Equipo: Equipo 1

TODO: Implementar dbo.fn_CalcularEdad, dbo.fn_CalcularPrecioConIVA (16%) y dbo.fn_EvaluarCredito (umbral 7500). Definir tipos, precisión, NULL y fechas límite; probar cumpleaños y límites monetarios.

Precondiciones: base AdventureWorks2014 restaurada y limpia (fase 01)
Parámetros y resultados esperados: ada función devuelve NULL si la entrada es NULL; fn_CalcularEdad devuelve la edad exacta en años, fn_CalcularPrecioConIVA el precio por 1.16, fn_EvaluarCredito 'Aprobado' o 'No aprobado' según el umbral de 7500.
Evidencia de ejecución: 03_programacion_tsql\Evidencia_Funciones\fn_CalcularEdad.png, 03_programacion_tsql\Evidencia_Funciones\fn_CalcularEdad.png, 03_programacion_tsql\Evidencia_Funciones\fn_CalcularPrecioConIVA.png, 03_programacion_tsql\Evidencia_Funciones\fn_CalcularPrecioConIVA_Verificacion.png, 03_programacion_tsql\Evidencia_Funciones\fn_EvaluarCredito.png

Este archivo contiene únicamente comentarios; no modifica la base.
*/ 
Precondiciones: Base AdventureWorks2014 restaurada y limpia.
Parametros y resultados esperados:
- dbo.fn_CalcularEdad(@FechaNacimiento DATE) devuelve la edad exacta en anos cumplidos a la fecha actual; devuelve NULL si la entrada es NULL.
- dbo.fn_CalcularPrecioConIVA(@PrecioLista MONEY) aplica 16% de IVA al precio de lista; devuelve NULL si la entrada es NULL. Ejemplo: SELECT dbo.fn_CalcularPrecioConIVA(100); devuelve 116.00.
- dbo.fn_EvaluarCredito(@LimiteCredito MONEY) devuelve 'Aprobado' si el limite es mayor o igual a $7,500, 'No aprobado' si es menor; devuelve NULL si la entrada es NULL.
Evidencia de ejecucion: 03_programacion_tsql\Evidencia_Funciones\fn_CalcularEdad.png, 03_programacion_tsql\Evidencia_Funciones\fn_CalcularPrecioConIVA.png, 03_programacion_tsql\Evidencia_Funciones\fn_EvaluarCredito.png
*/

/*
Cada funcion devuelve NULL si la entrada es NULL, fn_CalcularEdad devuelve la edad exacta en años
*/


-- ===========================================================
-- dbo.fn_CalcularEdad
-- Edad exacta en años / años cumplidos a la fecha actual.

CREATE OR ALTER FUNCTION dbo.fn_CalcularEdad
(
    @FechaNacimiento DATE
)
RETURNS INT
AS
BEGIN
    DECLARE @Hoy DATE = CAST(GETDATE() AS DATE);
    DECLARE @Edad INT;

    IF @FechaNacimiento IS NULL
        RETURN NULL;

    SET @Edad = DATEDIFF(YEAR, @FechaNacimiento, @Hoy);

    IF MONTH(@FechaNacimiento) > MONTH(@Hoy)
       OR (MONTH(@FechaNacimiento) = MONTH(@Hoy)
           AND DAY(@FechaNacimiento) > DAY(@Hoy))
    BEGIN
        SET @Edad = @Edad - 1;
    END;

    RETURN @Edad;
END;
GO

-- ============================================================
-- dbo.fn_CalcularPrecioConIVA
-- Precio de lista con 16% de IVA.}

CREATE OR ALTER FUNCTION dbo.fn_CalcularPrecioConIVA
(
    @PrecioLista MONEY
)
RETURNS MONEY
AS
BEGIN
    IF @PrecioLista IS NULL
        RETURN NULL;

    RETURN @PrecioLista * 1.16;
END;
GO

-- ============================================================
-- dbo.fn_EvaluarCredito
-- 'Aprobado' si el limite es mayor o igual a $7,500.

CREATE OR ALTER FUNCTION dbo.fn_EvaluarCredito
(
    @LimiteCredito MONEY
)
RETURNS NVARCHAR(20)
AS
BEGIN
    IF @LimiteCredito IS NULL
        RETURN NULL;

    IF @LimiteCredito >= 7500
        RETURN N'Aprobado';

    RETURN N'No aprobado';
END;
GO
