-- ===================================================
-- 6. Tabla de Hechos (Fact_Precio)
-- Contiene las claves for�neas y las m�tricas (hechos).
-- ===================================================


CREATE TABLE factPrecioMaterial (
    --key_Precio BIGINT IDENTITY(1,1) PRIMARY KEY NOT NULL, -- PK de la tabla de hechos (opcional, pero recomendado)
    -- Claves For�neas (FK) a las Dimensiones
    fecha_inicio_validez date NOT NULL,
    fecha_fin_validez date NOT NULL,
    id_lista_precio [varchar](5) NOT NULL,
    desc_lista_precio [varchar](50) NOT NULL,
    id_articulo INT NOT NULL,
    cod_clase_cond [varchar](5) NOT NULL,
	desc_clase_cond [varchar](50) NOT NULL,
    status_lib VARCHAR(10) NULL,   -- status_lib
    importe MONEY NOT NULL,        -- importe
    moneda CHAR(3) NOT NULL,          -- un
    cantidad_base NUMERIC(18, 5) NOT NULL, -- por
    um VARCHAR(10) NOT NULL, -- um: Unidad de medida
    
    -- Atributos degenerados y de baja cardinalidad
    
    -- Hechos (M�tricas)
	/*

    CONSTRAINT FK_Precio_ListaPrecio FOREIGN KEY (id_lista_precio)
        REFERENCES dimListaPrecios (lp),
        
    CONSTRAINT FK_Precio_Articulo FOREIGN KEY (id_articulo)
        REFERENCES dimArticulos (articulo)

		*/
        
);

CREATE TABLE tmp_factPrecioMaterial (
    --key_Precio BIGINT IDENTITY(1,1) PRIMARY KEY NOT NULL, -- PK de la tabla de hechos (opcional, pero recomendado)
    -- Claves For�neas (FK) a las Dimensiones
    fecha_inicio_validez date NOT NULL,
    fecha_fin_validez date NOT NULL,
    id_lista_precio [varchar](5) NOT NULL,
    id_articulo INT NOT NULL,
    cod_clase_cond [varchar](5) NOT NULL,
	desc_clase_cond [varchar](50) NOT NULL,
    status_lib VARCHAR(10) NULL,   -- status_lib
    importe MONEY NOT NULL,        -- importe
    moneda CHAR(3) NOT NULL,          -- un
    cantidad_base NUMERIC(18, 5) NOT NULL, -- por
    um VARCHAR(10) NOT NULL, -- um: Unidad de medida
    
    -- Atributos degenerados y de baja cardinalidad
    
    -- Hechos (M�tricas)
	/*

    CONSTRAINT FK_Precio_ListaPrecio FOREIGN KEY (id_lista_precio)
        REFERENCES dimListaPrecios (lp),
        
    CONSTRAINT FK_Precio_Articulo FOREIGN KEY (id_articulo)
        REFERENCES dimArticulos (articulo)

		*/
        
);
GO