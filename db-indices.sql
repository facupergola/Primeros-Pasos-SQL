-- ============================================================
-- INDICES EN POSTGRESQL
-- Base: db_indices
-- ============================================================

-- ------------------------------------------------------------
-- 1. CREAR LA TABLA
-- ------------------------------------------------------------
-- Se agrega PRIMARY KEY a id: PostgreSQL crea un indice automatico
-- para la clave primaria (y tambien para cada UNIQUE).
CREATE TABLE personas (
	id SERIAL PRIMARY KEY,
	nombre TEXT,
	edad INTEGER
);

-- ------------------------------------------------------------
-- 2. INSERTAR DATOS
-- ------------------------------------------------------------
INSERT INTO personas (nombre,edad) VALUES
('facu', 20),
('fran', 25),
('ego', 66),
('aye', 19),
('ceci', 45),
('benja', 22);

-- Con 6 filas PostgreSQL casi nunca usa un indice (le conviene leer
-- toda la tabla). Para ver la diferencia hacen falta muchos datos:
INSERT INTO personas (nombre, edad)
SELECT 'persona_' || g, 18 + (random() * 60)::INT
FROM generate_series(1, 100000) AS g;

-- Actualiza las estadisticas para que el planificador decida bien
ANALYZE personas;

-- ------------------------------------------------------------
-- 3. CONSULTA SIN INDICE
-- ------------------------------------------------------------
-- En el resultado buscar "Seq Scan" (lee toda la tabla)
-- y fijarse en el "Execution Time"
EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad > 40;

-- ------------------------------------------------------------
-- 4. CONSULTA CON INDICE
-- ------------------------------------------------------------
CREATE INDEX -- CREAR NUEVO INDICE
idx_personas_edad
ON personas -- indica en q tabla se crea el indice
(edad); -- columna q se va a indexar

-- Repetir la consulta y comparar: ahora deberia aparecer
-- "Index Scan" o "Bitmap Index Scan" en vez de "Seq Scan"
EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad > 40;

-- Con un rango muy grande (muchas filas) puede seguir usando Seq Scan,
-- porque leer casi toda la tabla es mas barato que ir por el indice.
-- Con pocos resultados el indice se nota mucho mas:
EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad = 70;

-- ------------------------------------------------------------
-- 5. OTRO TIPO DE INDICE: HASH
-- ------------------------------------------------------------
-- El indice anterior es B-TREE (el tipo por defecto).
-- Se cambia el nombre porque idx_personas_edad ya existe
-- (dos indices no pueden llamarse igual).
CREATE INDEX -- CREAR NUEVO TIPO DE INDICE
idx_personas_edad_hash
ON personas USING HASH(edad);

-- HASH solo sirve para igualdad (=). NO sirve para >, <, BETWEEN ni ORDER BY.
-- B-TREE sirve para =, >, <, BETWEEN, ORDER BY y LIKE 'abc%'.
EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad = 30;

-- ------------------------------------------------------------
-- 6. INDICE COMPUESTO (varias columnas)
-- ------------------------------------------------------------
-- El orden importa: sirve para filtrar por edad, o por edad y nombre,
-- pero no para filtrar solo por nombre.
CREATE INDEX idx_personas_edad_nombre
ON personas (edad, nombre);

EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad = 30 AND nombre = 'persona_500';

-- ------------------------------------------------------------
-- 7. INDICE UNICO
-- ------------------------------------------------------------
-- Ademas de acelerar busquedas, impide valores repetidos.
CREATE UNIQUE INDEX idx_personas_nombre_unico
ON personas (nombre);

-- Probar: esto deberia dar error por nombre duplicado
-- INSERT INTO personas (nombre, edad) VALUES ('facu', 30);

-- ------------------------------------------------------------
-- 8. INDICE PARCIAL (solo una parte de la tabla)
-- ------------------------------------------------------------
-- Ocupa menos espacio: indexa solo las filas que cumplen la condicion.
CREATE INDEX idx_personas_mayores_40
ON personas (edad)
WHERE edad > 40;

-- ------------------------------------------------------------
-- 9. INDICE SOBRE UNA EXPRESION
-- ------------------------------------------------------------
-- Para buscar sin importar mayusculas/minusculas.
CREATE INDEX idx_personas_nombre_lower
ON personas (LOWER(nombre));

EXPLAIN ANALYZE
SELECT * FROM personas
WHERE LOWER(nombre) = 'facu';

-- ------------------------------------------------------------
-- 10. VER LOS INDICES QUE EXISTEN
-- ------------------------------------------------------------
-- Lista de indices de la tabla con su definicion
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'personas';

-- Tamano de cada indice (los indices ocupan espacio en disco)
SELECT indexrelname AS indice,
       pg_size_pretty(pg_relation_size(indexrelid)) AS tamano
FROM pg_stat_user_indexes
WHERE relname = 'personas';

-- Cuantas veces se uso cada indice (idx_scan = 0 significa que no se usa)
SELECT indexrelname AS indice, idx_scan
FROM pg_stat_user_indexes
WHERE relname = 'personas';

-- ------------------------------------------------------------
-- 11. FORZAR EL USO O NO DEL INDICE (solo para practicar)
-- ------------------------------------------------------------
SET enable_seqscan = OFF; -- obliga a PostgreSQL a preferir indices
EXPLAIN ANALYZE
SELECT * FROM personas
WHERE edad > 40;
SET enable_seqscan = ON; -- volver al comportamiento normal

-- ------------------------------------------------------------
-- 12. MANTENIMIENTO Y BORRADO DE INDICES
-- ------------------------------------------------------------
-- Reconstruir un indice (util si se fragmenta o se corrompe)
REINDEX INDEX idx_personas_edad;

-- Borrar un indice
DROP INDEX idx_personas_edad_hash;
-- DROP INDEX IF EXISTS idx_personas_edad_hash; -- no da error si no existe

-- ------------------------------------------------------------
-- 13. CUANDO NO CONVIENE UN INDICE
-- ------------------------------------------------------------
-- * Tablas muy chicas (leer todo es mas rapido).
-- * Columnas con pocos valores distintos (ej: un campo sexo o activo/inactivo).
-- * Tablas con muchos INSERT/UPDATE/DELETE: cada indice hay que
--   actualizarlo en cada escritura, asi que mas indices = escrituras mas lentas.
-- * Indices que nunca se usan: ocupan espacio y no aportan nada.