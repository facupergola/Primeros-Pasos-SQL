-- ============================================================
-- PRIMERA PRUEBA: TABLA usuarios Y OPERACIONES BASICAS (CRUD)
-- Base: prueba
-- ============================================================
-- CRUD = Create (INSERT), Read (SELECT), Update (UPDATE), Delete (DELETE)

-- ------------------------------------------------------------
-- 1. CREAR LA TABLA
-- ------------------------------------------------------------
CREATE TABLE usuarios(
	id SERIAL PRIMARY KEY,
	nombre VARCHAR(100) NOT NULL,
	email VARCHAR(150) UNIQUE NOT NULL,
	edad smallint,
	creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- 2. INSERTAR DATOS (CREATE)
-- ------------------------------------------------------------
INSERT INTO usuarios
	(nombre, email, edad)
VALUES
	('Facu Pergola' , 'facu@gmail.com', 19),
	('Franco Tesei' , 'fran@gmail.com', 27);

-- Mas datos para poder practicar consultas
-- (una de las edades es NULL a proposito)
INSERT INTO usuarios (nombre, email, edad) VALUES
	('Ana Lopez', 'ana@gmail.com', 31),
	('Bruno Diaz', 'bruno@gmail.com', 25),
	('Carla Gomez', 'carla@gmail.com', 40),
	('Diego Perez', 'diego@gmail.com', NULL);

-- ------------------------------------------------------------
-- 3. CONSULTAR DATOS (READ)
-- ------------------------------------------------------------
SELECT * 
FROM usuarios;

SELECT nombre,email
FROM usuarios;

SELECT * 
FROM usuarios
WHERE edad > 25;

-- Ordenar: de menor a mayor edad (DESC para el orden contrario)
SELECT nombre, edad
FROM usuarios
ORDER BY edad ASC;
-- Los NULL salen al final en ASC. Para ponerlos primero: ORDER BY edad NULLS FIRST

-- Limitar la cantidad de resultados (los 3 mas grandes)
SELECT nombre, edad
FROM usuarios
ORDER BY edad DESC
LIMIT 3;

-- Rango y lista de valores
SELECT nombre, edad FROM usuarios WHERE edad BETWEEN 20 AND 30;
SELECT nombre, edad FROM usuarios WHERE edad IN (19, 40);

-- Combinar condiciones con AND / OR
SELECT nombre, edad FROM usuarios WHERE edad > 20 AND nombre LIKE 'F%';

-- Buscar texto: LIKE distingue mayusculas, ILIKE no
-- % significa "cualquier cantidad de caracteres"
SELECT nombre FROM usuarios WHERE nombre LIKE 'F%';        -- empiezan con F
SELECT nombre FROM usuarios WHERE nombre ILIKE '%perez%';  -- contienen "perez"
SELECT nombre FROM usuarios WHERE email LIKE '%@gmail.com';

-- Valores nulos: se usa IS NULL / IS NOT NULL (nunca = NULL)
SELECT nombre FROM usuarios WHERE edad IS NULL;
SELECT nombre FROM usuarios WHERE edad IS NOT NULL;

-- Funciones de resumen (agregacion)
SELECT COUNT(*) AS total_usuarios FROM usuarios;
SELECT COUNT(edad) AS con_edad FROM usuarios; -- COUNT(columna) no cuenta los NULL
SELECT MIN(edad) AS menor, MAX(edad) AS mayor, ROUND(AVG(edad), 1) AS promedio
FROM usuarios;

-- Agrupar: cuantos usuarios hay mayores y menores de 30
SELECT CASE WHEN edad >= 30 THEN '30 o mas'
            WHEN edad < 30 THEN 'menos de 30'
            ELSE 'sin dato' END AS grupo,
       COUNT(*) AS cantidad
FROM usuarios
GROUP BY grupo;

-- Eliminar repetidos y renombrar columnas
SELECT DISTINCT edad FROM usuarios;
SELECT nombre AS "Nombre completo", email AS "Correo" FROM usuarios;

-- ------------------------------------------------------------
-- 4. MODIFICAR DATOS (UPDATE)
-- ------------------------------------------------------------
UPDATE usuarios
SET email = 'facu.nuevo@gmail.com',
	edad = 20
WHERE id = 1;

-- Comprobar el cambio
SELECT * FROM usuarios WHERE id = 1;

-- RETURNING muestra la fila modificada sin hacer un SELECT aparte
UPDATE usuarios
SET edad = edad + 1
WHERE id = 2
RETURNING id, nombre, edad;

-- CUIDADO: un UPDATE (o DELETE) sin WHERE afecta a TODAS las filas.
-- No ejecutar salvo que sea lo que se quiere:
-- UPDATE usuarios SET edad = 0;
-- Buena practica: escribir primero el WHERE, o probarlo dentro de
-- una transaccion (BEGIN; ... ROLLBACK;) para poder deshacerlo.

-- ------------------------------------------------------------
-- 5. BORRAR DATOS (DELETE)
-- ------------------------------------------------------------
-- Antes de borrar, comprobar con un SELECT que se elige la fila correcta
SELECT * FROM usuarios WHERE email = 'diego@gmail.com';

DELETE FROM usuarios
WHERE email = 'diego@gmail.com'
RETURNING *;

-- ------------------------------------------------------------
-- 6. PRUEBAS QUE DAN ERROR (a proposito)
-- ------------------------------------------------------------
-- Para ejecutarlas: seleccionar la linea, Ctrl + / para sacar el "--"
-- y F5. Despues volver a comentarla.

-- a) Email repetido (UNIQUE): 'fran@gmail.com' ya existe
-- INSERT INTO usuarios (nombre, email, edad) VALUES ('Otro Fran', 'fran@gmail.com', 30);

-- b) Falta un campo obligatorio (NOT NULL): no se indico el email
-- INSERT INTO usuarios (nombre, edad) VALUES ('Sin Email', 30);

-- c) Nombre demasiado largo (VARCHAR(100) permite hasta 100 caracteres)
-- INSERT INTO usuarios (nombre, email) VALUES (REPEAT('a', 101), 'largo@gmail.com');

-- d) Edad fuera de rango: smallint llega hasta 32767
-- INSERT INTO usuarios (nombre, email, edad) VALUES ('Muy Viejo', 'viejo@gmail.com', 40000);

-- e) Tipo de dato incorrecto: la edad no puede ser texto
-- INSERT INTO usuarios (nombre, email, edad) VALUES ('Texto', 'texto@gmail.com', 'veinte');

-- Despues de un error, comprobar que no se guardo nada:
SELECT COUNT(*) FROM usuarios;

-- ------------------------------------------------------------
-- 7. MODIFICAR LA ESTRUCTURA DE LA TABLA (ALTER TABLE)
-- ------------------------------------------------------------
-- Agregar una columna (las filas existentes quedan con NULL)
ALTER TABLE usuarios ADD COLUMN ciudad VARCHAR(80);

UPDATE usuarios SET ciudad = 'La Plata' WHERE id IN (1, 2);
SELECT nombre, ciudad FROM usuarios;

-- Valor por defecto y restriccion para evitar edades absurdas
ALTER TABLE usuarios ALTER COLUMN ciudad SET DEFAULT 'Sin dato';
ALTER TABLE usuarios ADD CONSTRAINT chk_edad CHECK (edad BETWEEN 0 AND 120);

-- Probar (da error por el CHECK):
-- INSERT INTO usuarios (nombre, email, edad) VALUES ('Imposible', 'imp@gmail.com', 200);

-- Borrar la columna
ALTER TABLE usuarios DROP COLUMN ciudad;

-- ------------------------------------------------------------
-- 8. VER LA ESTRUCTURA DE LA TABLA
-- ------------------------------------------------------------
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'usuarios';

-- ------------------------------------------------------------
-- 9. VACIAR O BORRAR LA TABLA
-- ------------------------------------------------------------
-- TRUNCATE borra todas las filas pero conserva la tabla.
-- RESTART IDENTITY reinicia el contador del id en 1.
-- TRUNCATE TABLE usuarios RESTART IDENTITY;

-- DROP TABLE borra la tabla completa (estructura y datos).
-- DROP TABLE usuarios;