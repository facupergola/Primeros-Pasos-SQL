-- ============================================================
-- RELACIONES ENTRE TABLAS EN POSTGRESQL
-- Base: relaciones
-- ============================================================

-- ============================================================
-- 1. RELACION 1:N
-- ============================================================
-- EJEMPLO RELACION 1:N ; un cliente
-- puede tener muchos pedidos
-- La clave foranea (FOREIGN KEY) va en el lado "muchos" (pedidos).
CREATE TABLE clientes(
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL,
	email TEXT UNIQUE
);

CREATE TABLE pedidos(
	id SERIAL PRIMARY KEY,
	cliente_id INTEGER NOT NULL,
	total NUMERIC NOT NULL DEFAULT 0,
	fecha DATE NOT NULL DEFAULT CURRENT_DATE,
	FOREIGN KEY (cliente_id)
		REFERENCES clientes(id)
);

-- Datos de prueba (primero el lado "uno", despues el lado "muchos")
INSERT INTO clientes (nombre, email) VALUES
('Ana', 'ana@mail.com'),
('Bruno', 'bruno@mail.com'),
('Carla', 'carla@mail.com'); -- Carla no tiene pedidos

INSERT INTO pedidos (cliente_id, total) VALUES
(1, 1500),
(1, 2300),
(2, 800);

-- Probar: da error porque el cliente 99 no existe
-- INSERT INTO pedidos (cliente_id, total) VALUES (99, 100);

-- Pedidos de cada cliente (INNER JOIN: solo clientes que tienen pedidos)
SELECT c.nombre, p.id AS pedido, p.total
FROM clientes c
JOIN pedidos p ON p.cliente_id = c.id;

-- LEFT JOIN: trae TODOS los clientes, aunque no tengan pedidos
-- (Carla aparece con pedido en NULL)
SELECT c.nombre, p.id AS pedido, p.total
FROM clientes c
LEFT JOIN pedidos p ON p.cliente_id = c.id;

-- Cantidad de pedidos y total gastado por cliente
SELECT c.nombre,
       COUNT(p.id) AS cantidad_pedidos,
       COALESCE(SUM(p.total), 0) AS total_gastado
FROM clientes c
LEFT JOIN pedidos p ON p.cliente_id = c.id
GROUP BY c.nombre;

-- Una FOREIGN KEY NO crea indice automatico (la PRIMARY KEY si).
-- Conviene crearlo para que los JOIN y los DELETE sean rapidos:
CREATE INDEX idx_pedidos_cliente_id ON pedidos (cliente_id);

-- ------------------------------------------------------------
-- ON DELETE: que pasa al borrar un cliente que tiene pedidos
-- ------------------------------------------------------------
-- Por defecto (NO ACTION) da error: no deja borrar un cliente con pedidos.
-- Probar (da error):
-- DELETE FROM clientes WHERE id = 1;

-- Opciones al definir la clave foranea:
--   ON DELETE CASCADE   -> al borrar el cliente se borran sus pedidos
--   ON DELETE SET NULL  -> los pedidos quedan sin cliente (la columna debe permitir NULL)
--   ON DELETE RESTRICT  -> impide borrar (como el valor por defecto)
-- Para cambiarlo se borra la restriccion y se vuelve a crear:
ALTER TABLE pedidos DROP CONSTRAINT pedidos_cliente_id_fkey;

ALTER TABLE pedidos
ADD CONSTRAINT fk_pedidos_cliente
FOREIGN KEY (cliente_id) REFERENCES clientes(id)
ON DELETE CASCADE;

-- Ahora borrar a Ana tambien borra sus 2 pedidos:
-- DELETE FROM clientes WHERE id = 1;

-- -----------------------------------
-- 2. RELACION 1:1
-- -----------------------------------
-- EJEMPLO 1:1 ; una persona solo puede tener 1 pasaporte
-- y 1 pasaporte solo pertenece a 1 persona
-- El truco esta en el UNIQUE de la clave foranea: impide que
-- dos pasaportes apunten a la misma persona.

CREATE TABLE personas (
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL
);

CREATE TABLE pasaporte(
	id SERIAL PRIMARY KEY,
	persona_id INTEGER UNIQUE NOT NULL,
	numero TEXT UNIQUE NOT NULL,
	FOREIGN KEY ( persona_id) REFERENCES personas(id)
);

INSERT INTO personas (nombre) VALUES
('Diego'),
('Elena'); -- Elena no tiene pasaporte

INSERT INTO pasaporte (persona_id, numero) VALUES
(1, 'AAA111222');

-- Probar: da error porque Diego ya tiene un pasaporte (UNIQUE)
-- INSERT INTO pasaporte (persona_id, numero) VALUES (1, 'BBB333444');

-- Personas con su pasaporte (Elena aparece con numero NULL)
SELECT pe.nombre, pa.numero
FROM personas pe
LEFT JOIN pasaporte pa ON pa.persona_id = pe.id;

-- Personas que NO tienen pasaporte
SELECT pe.nombre
FROM personas pe
LEFT JOIN pasaporte pa ON pa.persona_id = pe.id
WHERE pa.id IS NULL;

-- -------------------------------------------
-- 3. RELACION N:N
-- -------------------------------------------
-- EJEMPLO N:N ; un estudiante puede tener muchas
-- asignaturas, y una asignatura puede tener muchos
-- estudiantes
-- No se puede resolver con una sola clave foranea: hace falta
-- una tabla intermedia que conecte las dos.

CREATE TABLE estudiantes(
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL
);

CREATE TABLE asignaturas(
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL
);

-- TABLA INTERMEDIA
-- La clave primaria compuesta evita inscribir dos veces al mismo
-- estudiante en la misma asignatura. Ademas puede guardar datos
-- propios de la relacion (fecha, nota).
CREATE TABLE inscripciones(
	estudiante_id INTEGER NOT NULL,
	asignatura_id INTEGER NOT NULL,
	fecha DATE NOT NULL DEFAULT CURRENT_DATE,
	nota NUMERIC CHECK (nota BETWEEN 0 AND 10),
	PRIMARY KEY (estudiante_id, asignatura_id),
	FOREIGN KEY (estudiante_id) REFERENCES estudiantes(id),
	FOREIGN KEY (asignatura_id) REFERENCES asignaturas(id)
	
);

-- La PRIMARY KEY ya sirve para buscar por estudiante_id.
-- Para buscar por asignatura_id hace falta otro indice:
CREATE INDEX idx_inscripciones_asignatura_id ON inscripciones (asignatura_id);

INSERT INTO estudiantes (nombre) VALUES
('Facu'),
('Fran'),
('Aye');

INSERT INTO asignaturas (nombre) VALUES
('Programacion'),
('Bases de Datos'),
('Arquitectura');

INSERT INTO inscripciones (estudiante_id, asignatura_id, nota) VALUES
(1, 1, 8),
(1, 2, 9),
(2, 1, 7),
(3, 3, NULL);

-- Probar: da error porque Facu ya esta inscripto en Programacion
-- INSERT INTO inscripciones (estudiante_id, asignatura_id) VALUES (1, 1);

-- Asignaturas de cada estudiante (dos JOIN, pasando por la tabla intermedia)
SELECT e.nombre AS estudiante, a.nombre AS asignatura, i.nota
FROM estudiantes e
JOIN inscripciones i ON i.estudiante_id = e.id
JOIN asignaturas a ON a.id = i.asignatura_id
ORDER BY e.nombre;

-- Estudiantes de cada asignatura y cuantos hay
SELECT a.nombre AS asignatura, COUNT(i.estudiante_id) AS cantidad_estudiantes
FROM asignaturas a
LEFT JOIN inscripciones i ON i.asignatura_id = a.id
GROUP BY a.nombre;

-- Promedio de notas por estudiante
SELECT e.nombre, ROUND(AVG(i.nota), 2) AS promedio
FROM estudiantes e
JOIN inscripciones i ON i.estudiante_id = e.id
GROUP BY e.nombre;

-- ------------------------------------------------------------
-- 4. AUTORRELACION (una tabla relacionada consigo misma)
-- ------------------------------------------------------------
-- Ejemplo: un empleado tiene un jefe, que tambien es un empleado.
CREATE TABLE empleados(
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL,
	jefe_id INTEGER REFERENCES empleados(id) -- puede ser NULL (el jefe maximo)
);

INSERT INTO empleados (nombre, jefe_id) VALUES
('Gerente', NULL),
('Supervisor', 1),
('Programador', 2);

-- Cada empleado con el nombre de su jefe (la misma tabla dos veces, con alias)
SELECT e.nombre AS empleado, j.nombre AS jefe
FROM empleados e
LEFT JOIN empleados j ON j.id = e.jefe_id;

-- ------------------------------------------------------------
-- 5. VER LAS RELACIONES QUE EXISTEN
-- ------------------------------------------------------------
-- Lista de todas las claves foraneas de la base
SELECT conname AS restriccion,
       conrelid::regclass AS tabla,
       confrelid::regclass AS referencia
FROM pg_constraint
WHERE contype = 'f';

-- ------------------------------------------------------------
-- 6. BORRAR LAS TABLAS (en orden inverso)
-- ------------------------------------------------------------
-- Primero las tablas "hijas" (las que tienen la FOREIGN KEY)
-- y despues las "padres". Al reves da error.
-- DROP TABLE inscripciones;
-- DROP TABLE estudiantes;
-- DROP TABLE asignaturas;
-- DROP TABLE pasaporte;
-- DROP TABLE personas;
-- DROP TABLE pedidos;
-- DROP TABLE clientes;
-- DROP TABLE empleados;
-- Atajo: DROP TABLE clientes CASCADE; borra tambien lo que depende de ella.

-- ------------------------------------------------------------
-- RESUMEN
-- ------------------------------------------------------------
-- 1:N -> FOREIGN KEY en el lado "muchos".
-- 1:1 -> FOREIGN KEY + UNIQUE.
-- N:N -> tabla intermedia con PRIMARY KEY compuesta.