-- 3.5.1 SO_FREEATTR_ITM01 (SUBGRUPO)
-- V2: Se eliminaron los giltros anteriores y se dejó solo el filtro tpmt in ('FERT','HAWA')
select distinct cod_subgrupo as ATTRIB,
subgrupo as DESCR
from dimArticulos
where  [tpmt] in ('FERT', 'HAWA')
and cod_subgrupo <> ''
order by subgrupo
--and cod_subgrupo='80000001'
--and estado = 'ACTIVO'
--and sector not like 'E%'
/*
where sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
*/


-- V2: Check inconsistencias enunicidad. 
-- Contar el número de subgrupos distintos por cod_subgrupo
SELECT
    t1.ATTRIB,
    COUNT(t1.DESCR) AS NUMERO_DE_SUBGRUPOS_DISTINTOS
FROM
    (
        -- Subconsulta (t1): Obtiene la lista DISTINTA de cod_subgrupo y subgrupo
        SELECT DISTINCT
            cod_subgrupo AS ATTRIB,
            subgrupo AS DESCR
        FROM
            dimArticulos
        WHERE
            [tpmt] IN ('FERT', 'HAWA')
            AND cod_subgrupo <> ''
            -- Mantenemos el filtro para el caso específico
            --AND cod_subgrupo = '80000100' 
    ) t1
GROUP BY
    t1.ATTRIB
ORDER BY
    NUMERO_DE_SUBGRUPOS_DISTINTOS DESC;








-- V1: Versión inicial del query
/*
"select distinct cod_subgrupo as ATTRIB,
subgrupo as DESCR
from dimArticulos
where sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
order by subgrupo"
*/






