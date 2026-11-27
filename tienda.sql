-- ============================================================
-- TRANSACCIONES EN POSTGRESQL
-- Base: tienda_online
-- ============================================================
-- Una transaccion agrupa varias operaciones para que se hagan
-- TODAS o NINGUNA. Ejemplo tipico: una transferencia de dinero
-- (si se descuenta de una cuenta, tiene que sumarse en la otra).

-- ------------------------------------------------------------
-- 1. CREAR LA TABLA
-- ------------------------------------------------------------
-- CHECK (saldo >= 0): impide que una cuenta quede en negativo.
-- Sirve para provocar errores y ver como funciona el ROLLBACK.
CREATE TABLE cuentas(
	id SERIAL PRIMARY KEY,
	nombre TEXT NOT NULL,
	saldo INTEGER NOT NULL DEFAULT 0 CHECK (saldo >= 0)
);

-- Se escribe 'facu' en minuscula: PostgreSQL distingue mayusculas
-- de minusculas en los textos. Con 'FACU' en el INSERT, el
-- WHERE nombre = 'facu' no encontraba ninguna fila y el UPDATE
-- no cambiaba nada.
INSERT INTO cuentas(nombre,saldo)
VALUES ( 'facu', 200000),
       ( 'fran', 150000);

SELECT * FROM cuentas;

-- ------------------------------------------------------------
-- 2. TRANSACCION BASICA: BEGIN + COMMIT
-- ------------------------------------------------------------
BEGIN; -- INICIAR LA TRANSSACICION A PARTR DE ACA LOS CAMBIOS NO VAN A SER DEFINITIVOS, OSEA SI LA TRANSACCION FALLA OSEA NADA SE VA A GUARDAD
UPDATE cuentas
SET saldo = saldo - 200
WHERE nombre = 'facu';

-- Antes del COMMIT se puede mirar como quedo (solo se ve desde
-- esta misma conexion; otras conexiones todavia ven el valor viejo)
SELECT * FROM cuentas;

COMMIT; -- SI TODO SALIO BIEN, AHORA SI HACE TODOS LOS CAMBIOS PERMANENTES

-- ------------------------------------------------------------
-- 3. ROLLBACK: CANCELAR LA TRANSACCION
-- ------------------------------------------------------------
-- ROLLBACK -- CANCELA UNA TRANSCACCION Y DEVUELVE LA BASE DE DATOS AL ESTADO ANTERIOR
-- (Solo tiene efecto dentro de una transaccion abierta con BEGIN.
-- Si se ejecuta solo, PostgreSQL avisa "no transaction in progress".)

BEGIN;
UPDATE cuentas
SET saldo = saldo - 500
WHERE nombre = 'facu';

SELECT * FROM cuentas; -- aca se ve el saldo ya descontado

ROLLBACK;

SELECT * FROM cuentas; -- el saldo volvio al valor de antes

-- ------------------------------------------------------------
-- 4. EL EJEMPLO CLASICO: TRANSFERENCIA ENTRE DOS CUENTAS
-- ------------------------------------------------------------
-- Dos UPDATE que tienen que ocurrir juntos: si uno falla, se
-- cancela todo y nadie pierde plata.
BEGIN;
UPDATE cuentas SET saldo = saldo - 1000 WHERE nombre = 'facu';
UPDATE cuentas SET saldo = saldo + 1000 WHERE nombre = 'fran';
COMMIT;

SELECT * FROM cuentas;

-- ------------------------------------------------------------
-- 5. QUE PASA CUANDO ALGO FALLA EN EL MEDIO
-- ------------------------------------------------------------
-- Facu no tiene tanto saldo: el CHECK (saldo >= 0) da error
-- en el primer UPDATE.
BEGIN;
UPDATE cuentas SET saldo = saldo - 999999999 WHERE nombre = 'facu'; -- ERROR
UPDATE cuentas SET saldo = saldo + 999999999 WHERE nombre = 'fran'; -- no se ejecuta

-- Despues de un error, la transaccion queda "abortada": PostgreSQL
-- rechaza cualquier otra instruccion hasta que se haga ROLLBACK.
ROLLBACK;

-- Ningun saldo cambio: se cancelo todo, incluso lo que estaba bien
SELECT * FROM cuentas;

-- ------------------------------------------------------------
-- 6. SAVEPOINT: PUNTOS DE GUARDADO DENTRO DE UNA TRANSACCION
-- ------------------------------------------------------------
-- Permite deshacer solo una parte, sin cancelar toda la transaccion.
BEGIN;
UPDATE cuentas SET saldo = saldo - 100 WHERE nombre = 'facu';

SAVEPOINT despues_del_primero;

UPDATE cuentas SET saldo = saldo - 50000 WHERE nombre = 'facu';

ROLLBACK TO SAVEPOINT despues_del_primero; -- deshace solo el segundo UPDATE

COMMIT; -- se guarda unicamente el primer descuento (100)

SELECT * FROM cuentas;

-- ------------------------------------------------------------
-- 7. BLOQUEAR UNA FILA: SELECT ... FOR UPDATE
-- ------------------------------------------------------------
-- Evita que otra conexion modifique la misma fila mientras esta
-- transaccion esta abierta (util para leer un saldo y despues
-- cambiarlo sin que nadie se meta en el medio).
BEGIN;
SELECT saldo FROM cuentas WHERE nombre = 'facu' FOR UPDATE;
UPDATE cuentas SET saldo = saldo - 300 WHERE nombre = 'facu';
COMMIT;

-- ------------------------------------------------------------
-- 8. PROBAR CON DOS CONEXIONES A LA VEZ (en pgAdmin)
-- ------------------------------------------------------------
-- Abrir dos pestanas de Query Tool sobre la misma base (A y B):
--   A: BEGIN;
--   A: UPDATE cuentas SET saldo = saldo - 100 WHERE nombre = 'facu';
--   B: SELECT * FROM cuentas;   -- B todavia ve el saldo viejo
--   A: COMMIT;
--   B: SELECT * FROM cuentas;   -- ahora B ve el cambio
-- Si B intenta hacer UPDATE de la misma fila antes del COMMIT de A,
-- se queda esperando hasta que A haga COMMIT o ROLLBACK.

-- Nivel de aislamiento por defecto (cuanto "ve" una transaccion de las otras)
SHOW transaction_isolation; -- por defecto: read committed

-- ------------------------------------------------------------
-- 9. SIN BEGIN: AUTOCOMMIT
-- ------------------------------------------------------------
-- Si no se escribe BEGIN, cada instruccion es su propia transaccion
-- y se guarda sola, al instante, sin posibilidad de ROLLBACK.
-- En pgAdmin la barra del Query Tool tiene un boton de
-- auto-commit: si esta activado, cada consulta se confirma sola.

-- ------------------------------------------------------------
-- RESUMEN: PROPIEDADES ACID
-- ------------------------------------------------------------
-- Atomicidad:     todo o nada.
-- Consistencia:   se respetan las reglas (CHECK, FOREIGN KEY, etc.).
-- Aislamiento:    una transaccion no ve a medias el trabajo de otra.
-- Durabilidad:    despues del COMMIT, los datos quedan guardados.
