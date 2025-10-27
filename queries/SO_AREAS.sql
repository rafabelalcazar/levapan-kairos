-- V9:
--Notas: Revisar ruta1 cuando tiene valor 0: La ruta1 cuando tiene el valor 0 se debe ignorar
-- Tomar clientes activos es decir que se debe filtrar por el campo blcon <> 'X'
-- Los clientes no se deben filtrar por el campo creado_el
-- Se debe traer el nombre de la ruta, para las areas que aplican ruta en su codigo
-- y concatenar en el campo DESCR el nombre de la ruta en texto (Esto se logra con inner join con [dimRutaVendedor]).

WITH ClientesNuevos AS (
    -- Primera CTE: Clientes creados en los últimos 36 meses con los campos necesarios
    SELECT DISTINCT
        cdis1,
        --unidad_negocio AS Cliente_Unidad_Negocio, -- Renombrar para evitar conflicto
        --formato,
		CASE
            WHEN cdis1 in (1,16) THEN formato -- No considerar 'formato' para la unicidad si cdis1 es <> 1 o 16
            ELSE NULL 
        END AS formato,
        gven1,
        --cliente, -- Corresponde a destinat en la lógica anterior
		CASE
            WHEN cdis1 = 14 THEN cliente -- No considerar 'cliente' para la unicidad si cdis1 es 14
            ELSE NULL -- Usar el 'cliente' real para otros cdis1 (incluyendo 14 y 1)
        END AS cliente,
		
		CASE
            WHEN cdis1 = 14 THEN dimClientes.nombre_cliente -- No considerar 'cliente' para la unicidad si cdis1 es 14
            ELSE NULL -- Usar el 'cliente' real para otros cdis1 (incluyendo 14 y 1)
        END AS nombre_cliente,
		
		--ruta1
		CASE
			WHEN cdis1 in (3,6,12,17,18) THEN ruta1 -- No considerar 'ruta1' para la unicidad si cdis1 es 1
			ELSE NULL
		END as ruta1,
        CASE
            -- Usamos TRY_CAST para verificar si es un entero (más seguro que ISNUMERIC)
            WHEN LEN(formato) >= 3 AND TRY_CAST(LEFT(formato, 3) AS INT) IS NOT NULL AND cdis1 in (1,16)
            -- Convertimos Formato_Codigo explícitamente a VARCHAR
            THEN CAST(LEFT(formato, 3) AS VARCHAR(10))
            ELSE NULL
        END AS Formato_Codigo
    FROM
        [IALEVAPAN_QA].[dbo].[dimClientes]
    WHERE
        --creado_el >= DATEADD(month, -36, GETDATE()) AND 
		blcon <> 'X' AND
		ruta1 <> 0 --La ruta 0 se ignora debido a que no es un vendedor real y no debería existir
),
CanalUnidad AS (
    -- Segunda CTE: Unidades de negocio y canal de distribución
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
        -- Nota: Asegúrate de que gven1 y ruta1 también se unan con '-' si es necesario.
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',CAST(CN.gven1 AS VARCHAR(20)), CAST(CN.ruta1 AS VARCHAR(20)))
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condición
    END AS AREA,
	CASE
        WHEN CN.cdis1 = 14 THEN CAST(CN.nombre_cliente as VARCHAR(20)) -- Si cdis1 es 14, usa el campo cliente
        
        -- Si cdis1 es 1 o 16: Formato_Codigo + '-' + gven1
        WHEN CN.cdis1 IN (1, 16) THEN --CN.Formato_Codigo + '-' + CN.gven1 
		CONCAT_WS('-',CAST(CN.formato AS VARCHAR(10)), CAST(DGV.grupo_vendedor AS VARCHAR(50)))
        
        WHEN CN.cdis1 IN (2, 4, 5) THEN DGV.grupo_vendedor -- Si cdis1 es 2, 4 o 5, usa el campo gven1
        
        -- Si cdis1 es 3, 6, 12, 17 o 18: gven1 + '-' + ruta1
        -- Nota: Asegúrate de que gven1 y ruta1 también se unan con '-' si es necesario.
		-- Recordar hacer concat entre textos de grupo vendedor y nombre de la ruta
        WHEN CN.cdis1 IN (3, 6, 12, 17, 18) THEN CONCAT_WS('-',DGV.grupo_vendedor, CAST(DRV.[ruta_vendedor] AS VARCHAR(50)) )
        ELSE NULL -- Valor por defecto si cdis1 no coincide con ninguna condición
    END AS DESCR,
	CU.cod_unidad AS MACROAREA,
    CN.cdis1,
    CN.formato,
    CN.cliente,
    CN.Formato_Codigo,
    CN.gven1,
	DGV.grupo_vendedor, -- Agregada la descripción del grupo de vendedor
    CN.ruta1,
	DRV.[ruta_vendedor],
    --CN.Cliente_Unidad_Negocio,
    CU.canal_de_distribucion,
    CU.cod_unidad,
    CU.Canal_Unidad_Negocio
FROM
    ClientesNuevos AS CN
INNER JOIN
    CanalUnidad AS CU
    ON CN.cdis1 = CU.cdis 
LEFT JOIN [IALEVAPAN_QA].[dbo].[dimGrupoVendedor] AS DGV
ON CN.gven1 = DGV.gven
	 --CN.cdis1 in (1)
LEFT JOIN [IALEVAPAN_QA].[dbo].[dimRutaVendedor] AS DRV
ON ruta1 = DRV.ruta
--WHERE NOT (CN.cdis1 IN (1, 16) AND CN.Formato_Codigo IS NULL) -- Condición para eliminar casos conflictivos por no tener Formato_Codigo en los canales 1 o 16
/*
WHERE gven1 IN (9,
113,
58,
24,
70,
36,
105,
116,
48,
31,
97)
*/
ORDER BY
    CN.cdis1, CN.gven1;

	

	