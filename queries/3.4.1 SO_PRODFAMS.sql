 select distinct cod_grupo as PRODFAM, grupo as DESCR,
cod_linea as MACROFAM, NULL as SEASGROUP,
cod_grupo as DSPGROUP, NULL as SERVCLAS
from dimArticulos
where [tpmt] in ('FERT', 'HAWA')
and cod_grupo <> ''
--and grupo like '%%'
/*
sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
*/
order by grupo





--Inconsistencias
--CHECK cod_grupo: 20013

select distinct cod_grupo as PRODFAM, grupo as DESCR,
cod_linea as MACROFAM, NULL as SEASGROUP,
cod_grupo as DSPGROUP, NULL as SERVCLAS
from dimArticulos
where [tpmt] in ('FERT', 'HAWA')
and cod_grupo <> ''
--and grupo like '%%'
/*
sector not like 'E%'
and estado = 'ACTIVO'
and grupo_art <> 'MATPRIMA'
and grupo_art <> 'BOLSAPLAS'
and grupo_art <> 'OTRASVTAS'
*/
order by cod_grupo



SELECT TOP (1000) [articulo]
      ,[uma]
      ,[grupo_art]
      ,[umb]
      ,[texto_breve_de_material]
      ,[jquia_productos]
      ,[linea]
      ,[grupo]
      ,[subgrupo]
      ,[unidad_de_negocio]
      ,[planta_origen]
      ,[marca_p]
      /*,[estado]
      ,[impuesto]
      ,[fabricante]
      ,[nombre_proveedor]
      ,[llave_articulos]
      ,[kilos_neto]
      ,[kilos_bruto]
      ,[cajas]
      ,[clasificacion]
      ,[mat_homol]
      ,[tipologia]
      ,[nit]
      ,[tpmt]
	  */
      ,[cod_linea]
      ,[cod_grupo]
      ,[cod_subgrupo]
      ,[cod_marca]
      ,[sector]
  FROM [IALEVAPAN_QA].[dbo].[dimArticulos]
  where [tpmt] in ('FERT', 'HAWA')
and cod_grupo <> ''
AND cod_grupo='20013'

