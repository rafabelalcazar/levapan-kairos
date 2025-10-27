/****** Script for SelectTopNRows command from SSMS  ******/
SELECT distinct TOP (1000) 
      [lp], lista_precios
  FROM [IALEVAPAN_QA].[dbo].[dimClientes]
  order by lp

  CREATE TABLE dimListaPrecios (
    -- La columna 'lp' contiene códigos alfanuméricos (01, EX, F1, etc.),
    -- por lo que usamos VARCHAR para asegurar que todos los valores encajen.
    -- La establecemos como la Clave Primaria.
    lp VARCHAR(5) NOT NULL PRIMARY KEY,
    
    -- Columna para el nombre descriptivo de la lista de precios.
    lista_precios VARCHAR(50) NOT NULL
);


  CREATE TABLE tmp_dimListaPrecios (
    -- La columna 'lp' contiene códigos alfanuméricos (01, EX, F1, etc.),
    -- por lo que usamos VARCHAR para asegurar que todos los valores encajen.
    -- La establecemos como la Clave Primaria.
    lp VARCHAR(5) NOT NULL,
    
    -- Columna para el nombre descriptivo de la lista de precios.
    lista_precios VARCHAR(50) NOT NULL
);

/*
INSERT INTO tmp_dimListaPrecios (lp, lista_precios)
SELECT DISTINCT TOP (1000)
    -- Asegúrate de que las columnas coincidan con las de la tabla de destino
    [lp],
    lista_precios
FROM 
    [IALEVAPAN_QA].[dbo].[dimClientes] -- Origen de los datos
ORDER BY 
    lp; -- Ordenamos para tomar los primeros 1000 registros de manera consistente

	*/