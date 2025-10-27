WITH CTE_DiaAnterior AS (
    SELECT
        [fecha],
        [anio],
        [mes],
        [dia],
        [dia_habil],
        -- Obtiene el valor de dia_habil del registro anterior, ordenado por fecha
        LAG([dia_habil], 1, 0) OVER (ORDER BY [fecha]) AS [dia_habil_anterior]
    FROM
        [IALEVAPAN_QA].[dbo].[dimCalendario]
)
SELECT
    
    [anio] AS YEAR,
    [mes] AS MONTH,
    [dia] AS WRKDAY,
    --[dia_habil] AS D,
    -- Si dia_habil es mayor que dia_habil_anterior, es un día hábil (1). De lo contrario, no (0).
    -- La primera fila (donde dia_habil_anterior es 0) siempre será 1 si dia_habil es > 0.
    -- Esto asume que el primer día de la tabla con dia_habil > 0 es un día hábil.
    CASE
        WHEN [dia_habil] > [dia_habil_anterior] THEN 1
        ELSE 0
    END AS D
FROM
    CTE_DiaAnterior
ORDER BY
    [fecha]
/*
OFFSET 0 ROWS -- Necesario para poder usar TOP/LIMIT en algunas versiones o simplemente para consistencia
FETCH NEXT 1000 ROWS ONLY; -- Limita la salida como en tu query original
*/