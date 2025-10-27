-- V11:
-- Notas: Se incluya el campo ce1 que se refiere al centro de despacho, se renombra con SRCELOC y FREEATTR6:
-- Además se incluyen los campos relacionados al centro COUNTRY, STATE, COUNTY, CITY desde dimCentrosLocations
-- Se incluye filtro para ignorar formato = 'nan' when cdis1 = 1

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
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
		,ce1
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X' AND
		ruta1 <> 0  --La ruta 0 se ignora debido a que no es un vendedor real y no deber�a existir
		AND NOT (formato = 'nan' AND cdis1 = 1)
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
	'VALIDAR REGION' as FREEATTR1,
    CN.cdis1 AS FREEATTR2,
	
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
	
    CN.gven1 AS FREEATTR3,
	--DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1 AS FREEATTR4,
	'VALIDAR PLANIFICADOR PERSON' AS FREEATTR5,
	--'VALIDAR CENTRO DE DESPACHO' AS FREEATTR6,
	cn.ce1 AS FREEATTR6,
	NULL AS FREEATTR7,
	NULL AS FREEATTR8,
	NULL AS FREEATTR9,
	NULL AS FREEATTR10,
	NULL AS ZEROCOHOR,
	cn.ce1 AS SRCELOC,
	DCL.fabkl AS COUNTRY,
	'DE DONDE SE OBTIENE?' AS STATE,
	NULL AS COUNTY,
	DCL.ciudad AS CITY 
	/*
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
	*/
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
INNER JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
INNER JOIN [IALEVAPAN_QA].[dbo].[dimCentrosLocations] AS DCL
ON cn.ce1 = DCL.code
	--where DESCR not like '%nan%'
ORDER BY
    CN.cdis1, CN.gven1;


--------------------------------------------------------------------------
-- V10:
-- Notas: Se incluya el campo ce1 que se refiere al centro de despacho, se renombra con SRCELOC y FREEATTR6:
-- Además se incluyen los campos relacionados al centro COUNTRY, STATE, COUNTY, CITY desde dimCentrosLocations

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
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
		,ce1
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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
	'VALIDAR REGION' as FREEATTR1,
    CN.cdis1 AS FREEATTR2,
	/*
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
	*/
    CN.gven1 AS FREEATTR3,
	--DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1 AS FREEATTR4,
	'VALIDAR PLANIFICADOR PERSON' AS FREEATTR5,
	--'VALIDAR CENTRO DE DESPACHO' AS FREEATTR6,
	cn.ce1 AS FREEATTR6,
	NULL AS FREEATTR7,
	NULL AS FREEATTR8,
	NULL AS FREEATTR9,
	NULL AS FREEATTR10,
	NULL AS ZEROCOHOR,
	cn.ce1 AS SRCELOC,
	DCL.fabkl AS COUNTRY,
	'DE DONDE SE OBTIENE?' AS STATE,
	NULL AS COUNTY,
	DCL.ciudad AS CITY 
	/*
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
	*/
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
INNER JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
INNER JOIN [IALEVAPAN_QA].[dbo].[dimCentrosLocations] AS DCL
ON cn.ce1 = DCL.code
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;


---------------------------------------------------------------------
-- V9:
-- Notas: Se incluya el campo ce1 que se refiere al centro de despacho, se renombra con SRCELOC y FREEATTR6:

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
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
		,ce1
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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
	'VALIDAR REGION' as FREEATTR1,
    CN.cdis1 AS FREEATTR2,
	/*
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
	*/
    CN.gven1 AS FREEATTR3,
	--DGV.grupo_vendedor, -- Agregada la descripci�n del grupo de vendedor
    CN.ruta1 AS FREEATTR4,
	'VALIDAR PLANIFICADOR PERSON' AS FREEATTR5,
	'VALIDAR CENTRO DE DESPACHO' AS FREEATTR6,
	cn.ce1 AS FREEATTR6,
	NULL AS FREEATTR7,
	NULL AS FREEATTR8,
	NULL AS FREEATTR9,
	NULL AS FREEATTR10,
	NULL AS ZEROCOHOR,
	cn.ce1 AS SRCELOC,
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






-- V8:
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
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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













/****** Script for SelectTopNRows command from SSMS  ******/

/*
  SELECT
    UN.cdis,
    DU.code as cod_unidad,
    UN.unidad_negocio,
    DU.descr
FROM
    [IALEVAPAN_QA].[dbo].[dimUnidadNegocio] AS UN
INNER JOIN
    [IALEVAPAN_QA].[dbo].[dimUnidades] AS DU
    ON UN.unidad_negocio = DU.descr;
	*/

SELECT
    A.cdis,
    A.canal_de_distribucion,
    B.cod_unidad,
    B.unidad_negocio
    --B.descr
FROM
    -- Primera consulta (dimCanal)
    (
        SELECT
            cdis,
            canal_de_distribucion
        FROM
            [IALEVAPAN_QA].[dbo].[dimCanal]
    ) AS A
INNER JOIN
    -- Segunda consulta (UnidadNegocio JOIN dimUnidades)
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
    ON A.cdis = B.cdis;


-----------------------------------


WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con el c�digo de formato extra�do
    SELECT DISTINCT TOP (1000)
        cdis1,
        unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        formato,
        gven1,
		--cliente,
		--ruta1,
        CASE
            WHEN LEN(formato) >= 3 AND ISNUMERIC(LEFT(formato, 3)) = 1
            THEN LEFT(formato, 3)
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE())
    -- NOTA: El ORDER BY en un CTE TOP (1000) solo garantiza la selecci�n de las primeras 1000 filas
    -- seg�n el orden, pero el orden se debe aplicar al SELECT final si se desea.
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
-- Consulta Final: Unir las dos CTEs
SELECT
    CN.cdis1,
    CN.formato,
    CN.Formato_Codigo,
    CN.gven1,
    CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
ORDER BY
    CN.cdis1, CN.gven1;

----------------------------------------------------

WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con los campos necesarios
    SELECT DISTINCT 
        cdis1,
        unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        formato,
        gven1,
        cliente, -- ***CAMPO A�ADIDO***
        ruta1,    -- ***CAMPO A�ADIDO***
        CASE
            WHEN LEN(formato) >= 3 AND ISNUMERIC(LEFT(formato, 3)) = 1
            THEN LEFT(formato, 3)
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE())
    -- NOTA: El ORDER BY en un CTE TOP (1000) solo garantiza la selecci�n de las primeras 1000 filas
    -- seg�n el orden, pero el orden se debe aplicar al SELECT final si se desea.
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
-- Consulta Final: Unir las dos CTEs e incluir la nueva columna area_ventas
SELECT
    CN.cdis1,
    CN.formato,
	CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
	CN.ruta1,
    CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas ***
    CASE CN.cdis1
        WHEN 14 THEN CN.cliente -- Si cdis1 es 14, usa el campo destinat
        WHEN 1 THEN CONCAT(CN.Formato_Codigo, CN.gven1) -- Si cdis1 es 1 o 16, concatena Formato_Codigo + gven1
        WHEN 16 THEN CONCAT(CN.Formato_Codigo, CN.gven1)
        WHEN 2 THEN CN.gven1 -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        WHEN 4 THEN CN.gven1
        WHEN 5 THEN CN.gven1
        WHEN 3 THEN CONCAT(CN.gven1, CN.ruta1) -- Si cdis1 es 3, 6, 12, 17 o 18, concatena gven1 + ruta1
        WHEN 6 THEN CONCAT(CN.gven1, CN.ruta1)
        WHEN 12 THEN CONCAT(CN.gven1, CN.ruta1)
        WHEN 17 THEN CONCAT(CN.gven1, CN.ruta1)
        WHEN 18 THEN CONCAT(CN.gven1, CN.ruta1)
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS area_ventas
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
ORDER BY
    CN.cdis1, CN.gven1;

--------------------------------------

WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        formato,
        gven1,
        cliente, -- Corresponde a destinat en la l�gica anterior
        ruta1,
        CASE
            WHEN LEN(formato) >= 3 AND ISNUMERIC(LEFT(formato, 3)) = 1
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE())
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
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
    CN.ruta1,
    CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas con concatenaciones a texto ***
    CASE
        WHEN CN.cdis1 = 14 THEN CN.cliente -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16, concatena Formato_Codigo + gven1 (CAST a VARCHAR para asegurar texto)
        WHEN CN.cdis1 IN (1, 16) THEN CONCAT(CAST(CN.Formato_Codigo AS VARCHAR(10)),'-', CAST(CN.gven1 AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CN.gven1 -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18, concatena gven1 + ruta1 (CAST a VARCHAR para asegurar texto)
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT(CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS area_ventas
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
ORDER BY
    CN.cdis1, CN.gven1;

-------------------------------------------

--V5:

WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los �ltimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        formato,
        gven1,
        cliente, -- Corresponde a destinat en la l�gica anterior
        ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (m�s seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL
            -- Convertimos Formato_Codigo expl�citamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        creado_el >= DATEADD(month, -36, GETDATE())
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
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
    CN.ruta1,
    CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
    CASE
        WHEN CN.cdis1 = 14 THEN CN.cliente -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN CAST(CN.Formato_Codigo AS VARCHAR(10), CAST(CN.gven1 AS VARCHAR(50))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN CN.gven1 -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Aseg�rate de que gven1 y ruta1 tambi�n se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT(CAST(CN.gven1 AS VARCHAR(50)), CAST(CN.ruta1 AS VARCHAR(50)))
        
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condici�n
    END AS area_ventas
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
ORDER BY
    CN.cdis1, CN.gven1;


	---------------------------
-- V6:
--Notas: Revisar ruta1 cuando tiene valor 0 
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
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
    CN.ruta1,
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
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
    END AS area_ventas
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;


--V7: Reajuste para eliminar duplicados en area_venta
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
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X'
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
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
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
	CU.cod_unidad AS MACROAREA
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

---------------------------------------------
-- V7:
--Notas: Revisar ruta1 cuando tiene valor 0 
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
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
    CN.ruta1,
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio,
    -- *** NUEVA COLUMNA area_ventas con concatenaciones a texto y separador '-' ***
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
    END AS area_ventas
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis -- **JOIN por el campo de distribuidor/cliente**
	--where CN.cdis1 in (1)
ORDER BY
    CN.cdis1, CN.gven1;


-- V8:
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
        creado_el >= DATEADD(month, -36, GETDATE()) AND 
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