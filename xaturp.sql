-- ============================================================================
--  XatuRP - Esquema de la base de datos
--  --------------------------------------------------------------------------
--  Servidor  : SA-MP 0.3.7 + plugin MySQL R41-4
--  Gamemode  : gamemodes/bare.pwn
--
--  Uso:
--      mysql -u root -p < xaturp.sql
--
--  El gamemode tambien crea estas tablas automaticamente en OnGameModeInit
--  con "CREATE TABLE IF NOT EXISTS". Este archivo existe por comodidad: las
--  definiciones son identicas, caracter por caracter, a las que construye el
--  codigo, de modo que da igual cual de los dos se ejecute primero.
--
--  Nota sobre el juego de caracteres: la base se crea en utf8mb4 y las tablas
--  declaran utf8 (= utf8mb3), igual que el gamemode. Es suficiente para nicks
--  y textos del servidor; las columnas indexadas son VARCHAR(24), muy por
--  debajo del limite de indice de InnoDB en ambos juegos de caracteres.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `xaturp`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_general_ci;

USE `xaturp`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
--  jugadores
--  Cuentas, economia, trabajo, posicion y estado de cada jugador
--  30 columnas
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `jugadores` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `usuario` VARCHAR(24) NOT NULL,
  `password` VARCHAR(64) NOT NULL,
  `salt` VARCHAR(16) NOT NULL,
  `nivel_admin` INT(2) NOT NULL DEFAULT 0,
  `dinero` INT(11) NOT NULL DEFAULT 1500,
  `banco` INT(11) NOT NULL DEFAULT 0,
  `puntaje` INT(11) NOT NULL DEFAULT 0,
  `muertes` INT(11) NOT NULL DEFAULT 0,
  `asesinatos` INT(11) NOT NULL DEFAULT 0,
  `trabajo` INT(3) NOT NULL DEFAULT -1,
  `trabajo_nivel` INT(3) NOT NULL DEFAULT 1,
  `trabajo_exp` INT(11) NOT NULL DEFAULT 0,
  `trabajo_ganado` INT(11) NOT NULL DEFAULT 0,
  `skin` INT(4) NOT NULL DEFAULT 298,
  `licencia` INT(1) NOT NULL DEFAULT 0,
  `interior` INT(3) NOT NULL DEFAULT 0,
  `mundo` INT(6) NOT NULL DEFAULT 0,
  `pos_x` FLOAT NOT NULL DEFAULT 1755.0,
  `pos_y` FLOAT NOT NULL DEFAULT -1852.0,
  `pos_z` FLOAT NOT NULL DEFAULT 13.3,
  `angulo` FLOAT NOT NULL DEFAULT 270.0,
  `salud` FLOAT NOT NULL DEFAULT 100.0,
  `chaleco` FLOAT NOT NULL DEFAULT 0.0,
  `color` INT(11) NOT NULL DEFAULT -1,
  `tiempo` INT(11) NOT NULL DEFAULT 0,
  `armas` VARCHAR(255) NOT NULL DEFAULT '',
  `ultimo_ingreso` VARCHAR(32) NOT NULL DEFAULT '',
  `registro_ip` VARCHAR(24) NOT NULL DEFAULT '',
  `baneado` INT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `usuario` (`usuario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

-- ----------------------------------------------------------------------------
--  vehiculos
--  Autos comprados en el concesionario (hasta 3 por jugador)
--  17 columnas
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `vehiculos` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `propietario` VARCHAR(24) NOT NULL,
  `modelo` INT(4) NOT NULL,
  `color1` INT(4) NOT NULL DEFAULT 1,
  `color2` INT(4) NOT NULL DEFAULT 1,
  `placa` VARCHAR(16) NOT NULL DEFAULT '',
  `km` FLOAT NOT NULL DEFAULT 0.0,
  `salud` FLOAT NOT NULL DEFAULT 1000.0,
  `combustible` FLOAT NOT NULL DEFAULT 100.0,
  `interior` INT(3) NOT NULL DEFAULT 0,
  `mundo` INT(6) NOT NULL DEFAULT 0,
  `pos_x` FLOAT NOT NULL DEFAULT 0.0,
  `pos_y` FLOAT NOT NULL DEFAULT 0.0,
  `pos_z` FLOAT NOT NULL DEFAULT 0.0,
  `angulo` FLOAT NOT NULL DEFAULT 0.0,
  `cerrado` INT(1) NOT NULL DEFAULT 0,
  `bloqueado` INT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_propietario` (`propietario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

-- ----------------------------------------------------------------------------
--  baneos
--  Sanciones por cuenta e IP con fecha de expiracion
--  7 columnas
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `baneos` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `usuario` VARCHAR(24) NOT NULL,
  `ip` VARCHAR(24) NOT NULL,
  `admin` VARCHAR(24) NOT NULL,
  `razon` VARCHAR(128) NOT NULL,
  `expira` DATETIME NOT NULL,
  `fecha` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_usuario` (`usuario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

-- ----------------------------------------------------------------------------
--  registros
--  Log de auditoria de las acciones de administracion
--  5 columnas
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `registros` (
  `id` INT(11) NOT NULL AUTO_INCREMENT,
  `usuario` VARCHAR(24) NOT NULL,
  `accion` VARCHAR(32) NOT NULL,
  `detalle` VARCHAR(255) NOT NULL,
  `fecha` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
--  Primer administrador
--  ----------------------------------------------------------------------------
--  El primer jugador que se registra queda con nivel 0. Registralo en el juego
--  y despues dale nivel 5 (dueno) con:
--
--      UPDATE `jugadores` SET `nivel_admin` = 5 WHERE `usuario` = 'TuNombre';
--
--  Niveles: 1 ayudante | 2 moderador | 3 admin | 4 jefe | 5 dueno
--  Los admins de RCON tambien tienen acceso a todos los comandos.
-- ----------------------------------------------------------------------------
