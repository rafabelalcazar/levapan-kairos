-- EL 2025-10-15: Se pide quitar los filtros de la versión inicial del query y solo aplicar el filtro de tpmt in ('FERT','HAWA')
select distinct cod_linea as MACROFAM, linea as DESCR from dimArticulos
where [tpmt] in ('FERT', 'HAWA')
order by linea


/*

select count(*) from dimArticulos
select distinct cod_linea, linea from dimArticulos
where sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
and cod_linea <> 'nan'
order by linea
*/