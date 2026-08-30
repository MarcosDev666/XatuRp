# XatuRP — Gamemode Roleplay para SA-MP 0.3.7

Gamemode roleplay completo en **español**, contenido en un solo archivo de código:
[`gamemodes/bare.pwn`](gamemodes/bare.pwn) (≈ 6.000 líneas). Guarda todo en **MySQL**
mediante el plugin **MySQL R41-4** (API moderna: `mysql_tquery`, `mysql_format`,
`cache_get_value_name_*`).

Compila **sin errores y sin advertencias** con Pawn 3.10.10 usando únicamente la
carpeta `include/` de este repositorio.

---

## Contenido

| Sistema | Detalle |
|---|---|
| **Cuentas** | Registro e inicio de sesión por TextDraw + diálogos, contraseña con SHA-256 + salt de 16 caracteres, 5 intentos, 120 s de tiempo límite, detección de cuentas baneadas al conectar |
| **Economía** | Efectivo y banco, `/depositar`, `/retirar`, `/pagar`, cheque de pago cada 5 min con interés bancario |
| **Trabajos (6)** | Taxista, Camionero, Basurero, Mecánico, Repartidor, Minero — con niveles, experiencia, rutas/puntos de recogida y vehículo de trabajo |
| **Concesionario (2)** | Catálogo de 24 vehículos, prueba de manejo de 3 minutos, compra, venta, hasta 3 autos por jugador, guardado en MySQL |
| **Vehículos** | Motor, luces, capó, puertas, baúl, cierre/apertura, kilometraje, combustible, daño y estacionado |
| **Licencias** | Licencia de conducir con costo, requisito para comprar autos |
| **Mecánicos** | Pedidos de `/asistencia` en tiempo real con cola de 8 pedidos |
| **Administración** | 5 niveles (ayudante → dueño), 28 comandos (47 nombres con alias), RCON aceptado, chat de staff `/a`, baneos con motivo y expiración |
| **Roleplay** | `/me`, `/do`, `/b` (OOC), `/s` (susurro), `/gritar`, reportes, HUD de trabajo, clima y hora configurables |
| **Persistencia** | Guardado automático cada 5 min, al desconectar y al cerrar el servidor |

---

## Requisitos

1. **Servidor SA-MP 0.3.7 R2** (o superior; también funciona en open.mp compatible).
   El binario `samp03svr` ya está en la raíz del repositorio.
2. **Plugin MySQL R41-4** (`mysql.so` en Linux / `mysql.dll` en Windows) en `plugins/`.
   Descárgalo de <https://github.com/pBlueG/SA-MP-MySQL/releases/tag/R41-4>.
   > El `include/a_mysql.inc` correspondiente **ya está incluido** en `include/`.
3. **MySQL 5.7+ o MariaDB 10+** con una base de datos creada (las tablas se crean solas).

---

## Instalación

```bash
# 1. Coloca el plugin del MySQL en la carpeta plugins/
cp mysql.so plugins/

# 2. Crea la base de datos y las tablas
mysql -u root -p < xaturp.sql
#    (alternativa: "CREATE DATABASE xaturp;" a secas -- el gamemode crea las
#     tablas por su cuenta en OnGameModeInit con CREATE TABLE IF NOT EXISTS)

# 3. Ajusta la conexion en gamemodes/bare.pwn (lineas 53-56)
#    #define DB_HOST  "127.0.0.1"
#    #define DB_USER  "root"
#    #define DB_PASS  ""
#    #define DB_NAME  "xaturp"

# 4. Arranca el servidor
./samp03svr
```

`server.cfg` ya viene configurado:

```
gamemode0 bare 1
plugins mysql
maxplayers 50
```

> Cambia `rcon_password` antes de exponer el servidor a Internet.

### Primer administrador

El primer jugador que se registra empieza con nivel 0. Para darte nivel 5:

```sql
UPDATE `jugadores` SET `nivel_admin` = 5 WHERE `usuario` = 'TuNombre';
```

En cuanto vuelvas a entrar ya tendrás `/setadmin` y el resto de comandos.

---

## Base de datos

Cuatro tablas, creadas con `CREATE TABLE IF NOT EXISTS` en `OnGameModeInit`.
El esquema completo está en **[`xaturp.sql`](xaturp.sql)**, listo para importar
con `mysql -u root -p < xaturp.sql`; sus definiciones son idénticas a las que
construye el código, así que da igual cuál de los dos se ejecute primero:

| Tabla | Contenido |
|---|---|
| `jugadores` | 30 columnas: cuenta, hash, salt, nivel de admin, dinero, banco, puntaje, muertes/asesinatos, trabajo y su nivel/exp/ganado, skin, licencia, interior, mundo, posición, ángulo, salud, chaleco, color, tiempo jugado, armas, último ingreso, IP |
| `vehiculos` | Autos comprados: propietario, modelo, colores, placa, km, salud, combustible, interior, mundo, posición, ángulo, cerrado |
| `baneos` | Cuenta, IP, administrador, motivo, fecha y expiración |
| `registros` | Registro de acciones de administración (log de auditoría) |

Las contraseñas se guardan como `SHA256(contraseña + salt)` en hexadecimal (64 caracteres)
con un salt aleatorio de 16 caracteres por cuenta. **El SHA-256 está implementado en
Pawn puro dentro del gamemode**, de modo que no depende de `SHA256_PassHash` (nativo
que sólo existe a partir de SA-MP 0.3.7 **R2-1**).

---

## Comandos

### Generales

| Comando | Descripción |
|---|---|
| `/ayuda`, `/comandos` | Lista de comandos disponibles |
| `/stats`, `/estadisticas` | Tus estadísticas |
| `/id` | Tu ID de jugador |
| `/hora`, `/tiempo` | Hora y clima del servidor |
| `/jugadores` | Jugadores conectados |
| `/admines` | Miembros del staff conectados |
| `/salir` | Guarda y sale |
| `/me [acción]`, `/do [hecho]` | Rol |
| `/b [mensaje]` | Chat OOC global |
| `/s [mensaje]` | Susurrar a los cercanos |
| `/gritar [mensaje]` | Gritar (rango mayor) |
| `/reportar [id] [motivo]` | Reportar a un jugador |
| `/reportes` | Ver tus reportes (staff) |

### Dinero

`/dinero` `/efectivo` `/banco` `/depositar [monto]` `/retirar [monto]` `/pagar [id] [monto]`
`/licencia` `/comprarlicencia`

### Trabajos

`/trabajos` `/dejartrabajo` `/carga` `/asistencia` `/asistencias` `/reparar`

### Concesionario y vehículos

`/concesionario` `/catalogo` `/comprar [n]` `/probar [n]` `/devolver` `/vehiculos` `/autos`
`/misautos` `/vender [n]` `/estacionar` `/motor` `/luces` `/capot` `/puertas` `/baul`
`/cerrar` `/abrir`

---

## Trabajos

| # | Trabajo | Vehículo | Skin | Pago base | Tipo | Depósito |
|---|---|---|---|---|---|---|
| 1 | **Taxista** | Taxi (420) | 255 | $120 | Ruta | El Corona (1755.0, -1852.0) |
| 2 | **Camionero** | Roadtrain (515) | 206 | $220 | Ruta | Ocean Docks (2264.7, -2335.1) |
| 3 | **Basurero** | Trashmaster (408) | 274 | $140 | Recolección | Ocean Flats (2189.0, -2649.4) |
| 4 | **Mecánico** | Tow Truck (525) | 265 | $260 | Pedidos | Ocean Docks (2510.3, -2629.5) |
| 5 | **Repartidor** | Faggio (462) | 155 | $2 | Ruta | Little Mexico (1235.2, -1608.6) |
| 6 | **Minero** | Walton (478) | 180 | $4 | Recolección | Cantera de Flint (2635.2, 848.0) |

* El **pago final** depende del nivel: `pago base + nivel × 15` en rutas,
  `pago/4` por cada punto de recogida y `pago × 2` al entregar la carga completa,
  `pago + nivel × 20` por reparación en mecánicos.
* Se sube de nivel cada `nivel × 10` entregas.
* Todos los depósitos tienen un checkpoint y un rótulo 3D.

---

## Concesionarios

| Concesionario | Ubicación |
|---|---|
| Concesionario El Corona | 1786.0, -1894.0, 13.0 (Los Santos) |
| Concesionario Auto Bahn | 2150.0, 1420.0, 10.8 (Las Venturas) |

Catálogo de 24 vehículos, desde **Manana ($9.000)** hasta **Infernus ($220.000)**,
pasando por Sentinel, Sultan, Elegy, Bullet, Turismo, Super GT, Buffalo, NRG-500 y Stretch.
Se puede **probar** cualquier modelo durante 180 segundos antes de comprarlo.

---

## Administración

Cinco niveles (`nivel_admin` en la base de datos). `/acmds` muestra los comandos de tu nivel.

| Nivel | Comandos |
|---|---|
| **1 · Ayudante** | `/a` `/ir` `/traer` `/ver` `/kick` `/mute` `/unmute` `/reportes` |
| **2 · Moderador** | `/ban` `/unban` `/slap` `/congelar` `/descongelar` `/curar` `/armar` `/desarmar` `/verstats` |
| **3 · Administrador** | `/anunciar` `/dardinero` `/skin` `/sethora` `/setclima` `/guardartodos` |
| **4 · Jefe** | `/crearveh` `/borrarveh` `/reparartodos` |
| **5 · Dueño** | `/setadmin` |

Los administradores de RCON (`IsPlayerAdmin`) también tienen acceso.
Todos los `/ir`, `/traer`, `/ver`, `/kick`, `/mute`, `/slap`, `/congelar` aceptan
**ID o nombre** como parámetro.

---

## Configuración

Todo lo ajustable está en la sección `01. CONFIGURACIÓN` de `gamemodes/bare.pwn`:

```pawn
#define DB_HOST        "127.0.0.1"
#define DB_USER        "root"
#define DB_PASS        ""
#define DB_NAME        "xaturp"

#define NOMBRE_SERVIDOR  "XatuRP"
#define DINERO_INICIAL   1500
#define PAGO_BASE        250      /* sueldo minimo por cheque */
#define INTERES_BANCO    1        /* % por cheque             */
#define COSTO_HOSPITAL   500
#define PRECIO_LICENCIA  5000

#define TIEMPO_LOGIN     120      /* segundos para loguearse  */
#define TIEMPO_SUELDO    300      /* cheque cada 5 minutos    */
#define TIEMPO_GUARDADO  300      /* guardado automatico      */

#define MAX_VEH_PROPIOS  400
#define MAX_VEH_JUGADOR  3
#define MAX_INTENTOS     5
```

---

## Compilación

```bash
pawncc gamemodes/bare.pwn -iinclude -ogamemodes/bare.amx
# Pawn compiler 3.10.10 -> 0 errores, 0 advertencias
```

El archivo `gamemodes/bare.amx` ya compilado está incluido en el repositorio.

---

## Notas técnicas

* **Un solo archivo.** Todo el gamemode vive en `gamemodes/bare.pwn`, dividido en
  8 secciones numeradas (configuración, inicialización, cuentas, comandos, trabajos,
  vehículos, administración, utilidades).
* **Sin plugins extra.** No usa `sscanf`, `streamer` ni `crashdetect`: el parseo de
  comandos y la carga de spawns son propios.
* **ASCII puro.** El código no usa tildes ni `ñ` para evitar problemas de codificación
  entre editores; los textos en el juego están en español sin acentos.
* **SHA-256 en Pawn puro** (`SHA256_Inicio` / `_Actualizar` / `_Final` / `_Hex` /
  `HashClave`), validado contra los vectores de prueba oficiales de FIPS 180-4
  (`""`, `"abc"`, el vector de 56 bytes, 63/64/65 bytes y 1.000.000 de bytes).
* **Seguridad en consultas.** Todas las cadenas que llegan del jugador pasan por `%e`
  de `mysql_format` (escapado por el propio MySQL), nunca se concatenan en crudo.
* **Tokens de sesión.** Cada conexión tiene un token; los callbacks y temporizadores
  pendientes de una sesión anterior quedan invalidados si el slot se reutiliza.
