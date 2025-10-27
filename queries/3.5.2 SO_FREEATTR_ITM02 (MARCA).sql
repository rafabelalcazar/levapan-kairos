-- 3.5.2 SO_FREEATTR_ITM02 (MARCA)
--V2: Se eliminaron los filtros anteriores y se dejó solo el filtro tpmt in ('FERT','HAWA')
select distinct cod_marca as ATTRIB,
marca_p as DESCR
from dimArticulos
where [tpmt] in ('FERT', 'HAWA')
--sector not like 'E%'
/*
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
*/
order by marca_p



--V1
/*
select distinct cod_marca as ATTRIB,
marca_p as DESCR
from dimArticulos
where sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
order by marca_p
*/