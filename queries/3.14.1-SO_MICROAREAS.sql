/****** Script for SelectTopNRows command from SSMS  ******/
-- V3: SO_MICROAREAS
--Notas: Revisar ruta1 cuando tiene valor 0: La ruta1 cuando tiene el valor 0 se debe ignorar
-- Tomar clientes activos es decir que se debe filtrar por el campo blcon <> 'X'
-- Se elimina el filtro de los ultimos 36 meses para considerar todos los clientes activos
-- Ignorar donde formato = 'nan' and cdis1 = 1
WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        --unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        --formato,
		CASE
            WHEN cdis1 in (1,16) THEN formato -- No considerar 'formato' para la unicidad si cdis1 es 1 o 16
            ELSE NULL 
        END AS formato,
        gven1,
        --cliente, -- Corresponde a destinat en la l�gica anterior
		CASE
            WHEN cdis1 = 14 THEN cliente -- No considerar 'cliente' para la unicidad si cdis1 es 1
            ELSE NULL -- Usar el 'cliente' real para otros cdis1 (incluyendo 14 y 1)
        END AS cliente,
		--ruta1
		CASE
			WHEN cdis1 in (3,6,12,17,18) THEN ruta1 -- No considerar 'ruta1' para la unicidad si cdis1 es 1
			WHEN cdis1 in (2,4,5) THEN ruta1
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        --creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X' AND
		ruta1 <> 0 AND --La ruta 0 se ignora debido a que no es un vendedor real y no deber�a existir
		NOT (formato = 'nan' AND cdis1 = 1)
),
CanalUnidad AS (
    -- Segunda CTE: Unidades de negocio y canal de distribuci�n
    SELECT
        A.cdis,
        A.canal_de_distribucion,
        B.cod_unidad,
        B.unidad_negocio AS Canal_Unidad_Negocio -- Renombrar para evitar conflicto
    FROM
        [IALEVAPAN_QA].[dbo].[dimCanal] AS A
    INNER JOIN
        (
            SELECT
                UN.cdis,
                DU.code AS cod_unidad,
                UN.unidad_negocio,
                DU.descr
            FROM
                [IALEVAPAN_QA].[dbo].[dimUnidadNegocio] AS UN
            INNER JOIN
                [IALEVAPAN_QA].[dbo].[dimUnidades] AS DU
                ON UN.unidad_negocio = DU.descr
        ) AS B
    ON A.cdis = B.cdis
)
-- Consulta Final: Unir las dos CTEs e incluir la nueva columna area_ventas con concatenaciones como texto

SELECT
-- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
	CASE 
		WHEN CN.cdis1 IN (2,4,5) THEN CAST(CN.ruta1 AS varchar(20)) 
		ELSE (CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END)
	END AS MICROAREA,
    CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS AREA,
	CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CN.formato , CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN DGV.grupo_vendedor -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',DGV.grupo_vendedor, CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS DESCR,
	CU.cod_unidad AS MACROAREA,
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
	DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1,
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
INNER JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;
---------------------------------------------------------------------


/****** Script for SelectTopNRows command from SSMS  ******/
-- V2: SO_MICROAREAS
--Notas: Revisar ruta1 cuando tiene valor 0: La ruta1 cuando tiene el valor 0 se debe ignorar
-- Tomar clientes activos es decir que se debe filtrar por el campo blcon <> 'X'
-- Se elimina el filtro de los ultimos 36 meses para considerar todos los clientes activos
WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los últimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        --unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        --formato,
		CASE
            WHEN cdis1 in (1,16) THEN formato -- No considerar 'formato' para la unicidad si cdis1 es 1 o 16
            ELSE NULL 
        END AS formato,
        gven1,
        --cliente, -- Corresponde a destinat en la l�gica anterior
		CASE
            WHEN cdis1 = 14 THEN cliente -- No considerar 'cliente' para la unicidad si cdis1 es 1
            ELSE NULL -- Usar el 'cliente' real para otros cdis1 (incluyendo 14 y 1)
        END AS cliente,
		--ruta1
		CASE
			WHEN cdis1 in (3,6,12,17,18) THEN ruta1 -- No considerar 'ruta1' para la unicidad si cdis1 es 1
			WHEN cdis1 in (2,4,5) THEN ruta1
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        --creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X' AND
		ruta1 <> 0 --La ruta 0 se ignora debido a que no es un vendedor real y no deber�a existir
),
CanalUnidad AS (
    -- Segunda CTE: Unidades de negocio y canal de distribuci�n
    SELECT
        A.cdis,
        A.canal_de_distribucion,
        B.cod_unidad,
        B.unidad_negocio AS Canal_Unidad_Negocio -- Renombrar para evitar conflicto
    FROM
        [IALEVAPAN_QA].[dbo].[dimCanal] AS A
    INNER JOIN
        (
            SELECT
                UN.cdis,
                DU.code AS cod_unidad,
                UN.unidad_negocio,
                DU.descr
            FROM
                [IALEVAPAN_QA].[dbo].[dimUnidadNegocio] AS UN
            INNER JOIN
                [IALEVAPAN_QA].[dbo].[dimUnidades] AS DU
                ON UN.unidad_negocio = DU.descr
        ) AS B
    ON A.cdis = B.cdis
)
-- Consulta Final: Unir las dos CTEs e incluir la nueva columna area_ventas con concatenaciones como texto

SELECT
-- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
	CASE 
		WHEN CN.cdis1 IN (2,4,5) THEN CAST(CN.ruta1 AS varchar(20)) 
		ELSE (CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END)
	END AS MICROAREA,
    CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS AREA,
	CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CN.formato , CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN DGV.grupo_vendedor -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',DGV.grupo_vendedor, CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS DESCR,
	CU.cod_unidad AS MACROAREA,
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
	DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1,
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
INNER JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;


---------------------------------------------------------------------

/****** Script for SelectTopNRows command from SSMS  ******/
-- V1: SO_MICROAREAS
--Notas: Revisar ruta1 cuando tiene valor 0: La ruta1 cuando tiene el valor 0 se debe ignorar
-- Tomar clientes activos es decir que se debe filtrar por el campo blcon <> 'X'
WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        --unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        --formato,
		CASE
            WHEN cdis1 in (1,16) THEN formato -- No considerar 'formato' para la unicidad si cdis1 es 1 o 16
            ELSE NULL 
        END AS formato,
        gven1,
        --cliente, -- Corresponde a destinat en la l�gica anterior
		CASE
            WHEN cdis1 = 14 THEN cliente -- No considerar 'cliente' para la unicidad si cdis1 es 1
            ELSE NULL -- Usar el 'cliente' real para otros cdis1 (incluyendo 14 y 1)
        END AS cliente,
		--ruta1
		CASE
			WHEN cdis1 in (3,6,12,17,18) THEN ruta1 -- No considerar 'ruta1' para la unicidad si cdis1 es 1
			WHEN cdis1 in (2,4,5) THEN ruta1
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        --creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X' AND
		ruta1 <> 0 --La ruta 0 se ignora debido a que no es un vendedor real y no deber�a existir
),
CanalUnidad AS (
    -- Segunda CTE: Unidades de negocio y canal de distribuci�n
    SELECT
        A.cdis,
        A.canal_de_distribucion,
        B.cod_unidad,
        B.unidad_negocio AS Canal_Unidad_Negocio -- Renombrar para evitar conflicto
    FROM
        [IALEVAPAN_QA].[dbo].[dimCanal] AS A
    INNER JOIN
        (
            SELECT
                UN.cdis,
                DU.code AS cod_unidad,
                UN.unidad_negocio,
                DU.descr
            FROM
                [IALEVAPAN_QA].[dbo].[dimUnidadNegocio] AS UN
            INNER JOIN
                [IALEVAPAN_QA].[dbo].[dimUnidades] AS DU
                ON UN.unidad_negocio = DU.descr
        ) AS B
    ON A.cdis = B.cdis
)
-- Consulta Final: Unir las dos CTEs e incluir la nueva columna area_ventas con concatenaciones como texto

SELECT
-- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
	CASE 
		WHEN CN.cdis1 IN (2,4,5) THEN CAST(CN.ruta1 AS varchar(20)) 
		ELSE (CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END)
	END AS MICROAREA,
    CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.Formato_Codigo AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CAST(CN.gven1 AS VARCHAR(50)) -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS AREA,
	CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.formato AS VARCHAR(10)), CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN DGV.grupo_vendedor -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',DGV.grupo_vendedor, CAST(CN.ruta1 AS VARCHAR(50)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS DESCR,
	CU.cod_unidad AS MACROAREA,
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
	DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1,
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
INNER JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;