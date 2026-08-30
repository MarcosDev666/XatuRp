/* ==========================================================================
 *
 *   X X   A A   TTTTT  U   U   RRRR   PPPP       RRRR   PPPP
 *    X   A A     T     U   U   R   R  P   P      R   R  P   P
 *    X   AAA     T     U   U   RRRR   PPPP       RRRR   PPPP
 *    X   A A     T     U   U   R  R   P          R      P
 *   X X  A A     T      UUU    R   R  P          R      P
 *
 *   XatuRP - Gamemode Roleplay completo
 *   ------------------------------------------------------------------------
 *   Archivo   : gamemodes/bare.pwn
 *   Version   : 1.0.0
 *   Servidor  : SA-MP 0.3.7 R2 (o open.mp compatible)
 *   Plugin    : MySQL R41-4  (a_mysql.inc - mysql_tquery / mysql_format)
 *   Lenguaje  : Espanol
 *
 *   CONTENIDO
 *   ---------
 *    01. Configuracion, defines, enums y variables globales
 *    02. main / OnGameModeInit / OnGameModeExit / timers
 *    03. Base de datos: tablas, conexion, carga y guardado de jugadores
 *    04. Sistema de login y registro (TextDraw + Dialogos)
 *    05. Spawn, muerte, hospital y guardado automatico
 *    06. Chat roleplay (/me, /do, /b, /s) y chat local por distancia
 *    07. Comandos de jugador (dinero, banco, licencia, vehiculos, ayuda)
 *    08. Sistema de trabajos (6 trabajos con progresion)
 *    09. Concesionario de vehiculos (compra, prueba, placas)
 *    10. Sistema de administracion (6 niveles) y baneos por MySQL
 *    11. Utilidades (cadenas, formato, SHA-256 puro en Pawn, distancias)
 *
 *   NOTA SOBRE ACENTOS
 *   ------------------
 *   El cliente de SA-MP usa codificacion de un byte (cp1252). Para que el
 *   texto se vea correcto dentro del juego, este archivo se mantiene en
 *   ASCII puro (sin tildes ni enie). No lo conviertas a UTF-8.
 *
 * ========================================================================== */

#include <a_samp>
#include <a_mysql>
#include <core>
#include <float>

#pragma tabsize 4
#pragma dynamic 262144

/* ==========================================================================
 *  01. CONFIGURACION, DEFINES, ENUMS Y VARIABLES GLOBALES
 * ========================================================================== */

/* ------------------------- Conexion a la base de datos ------------------ */
#define DB_HOST                 "127.0.0.1"
#define DB_USER                 "root"
#define DB_PASS                 ""
#define DB_NAME                 "xaturp"

/* ------------------------- Datos del servidor --------------------------- */
#define NOMBRE_SERVIDOR         "XatuRP"
#define NOMBRE_LARGO            "XatuRP | Roleplay en Espanol"
#define VERSION_GM              "1.0.0"
#define COLOR_SERVIDOR          0x33AA33AA

/* ------------------------- Economia ------------------------------------- */
#define DINERO_INICIAL          1500
#define BANCO_INICIAL           0
#define PAGO_BASE               250        /* sueldo minimo por cheque       */
#define INTERES_BANCO           1          /* % por cheque                   */
#define COSTO_HOSPITAL          500
#define PRECIO_LICENCIA         5000
#define PORCENTAJE_VENTA_ESTADO 50         /* % del precio al vender el auto */

/* ------------------------- Tiempos (segundos) --------------------------- */
#define TIEMPO_LOGIN            120        /* para iniciar sesion            */
#define TIEMPO_SUELDO           300        /* cheque de pago cada 5 minutos  */
#define TIEMPO_GUARDADO         300        /* guardado automatico            */
#define TIEMPO_RESPAWN          5          /* segundos muerto antes de revivir*/
#define TIEMPO_PRUEBA_VEH       180        /* prueba de manejo               */
#define INTERVALO_TRABAJO       1000       /* 1 segundo                      */

/* ------------------------- Limites -------------------------------------- */
#define MAX_VEH_PROPIOS         400
#define MAX_VEH_JUGADOR         3
#define MAX_ASISTENCIAS         8
#define MAX_INTENTOS            5
#define MAX_REPORTE_LEN         96
#define MAX_MENSAJE             144
#define LONG_USUARIO            25
#define LONG_PLACA              16
#define LONG_ARMA               256

/* ------------------------- Colores de mensajes -------------------------- */
#define C_ERROR                 0xFF4444FF
#define C_OK                    0x33FF33FF
#define C_INFO                  0x33CCFFAA
#define C_AVISO                 0xFFFF00AA
#define C_DINERO                0xFFCC00AA
#define C_ADMIN                 0xFF66CCFF
#define C_TRABAJO               0xFF9933FF
#define C_RP                    0xC2A2DAFF
#define C_OOC                   0x8080C0FF
#define C_CHAT                  0xFFFFFFFF

/* ------------------------- Dialogos ------------------------------------- */
#define DLG_MENU                1
#define DLG_USUARIO             2
#define DLG_PASSWORD            3
#define DLG_PASSWORD2           4
#define DLG_TRABAJOS            5
#define DLG_TRABAJO_CONFIRM     6
#define DLG_BANCO               7
#define DLG_CATALOGO            8
#define DLG_COMPRA_CONFIRM      9
#define DLG_VEHICULOS           10
#define DLG_AYUDA               11
#define DLG_ADMIN               12
#define DLG_ADMIN_ACCION        13
#define DLG_BAN                 14
#define DLG_REPORTE             15
#define DLG_AYUDA_CAT           16
#define DLG_BANCO_MONTO         17
#define DLG_PRUEBA              18
#define DLG_JUGADORES           19

/* ------------------------- TextDraws ------------------------------------ */
#define TD_CANTIDAD             8

/* ------------------------- Trabajos ------------------------------------- */
#define MAX_TRABAJOS            6
#define TRABAJO_NINGUNO         (-1)     /* desempleado: no es indice valido */
#define TRABAJO_TAXISTA         0
#define TRABAJO_CAMIONERO       1
#define TRABAJO_BASURERO        2
#define TRABAJO_MECANICO        3
#define TRABAJO_REPARTIDOR      4
#define TRABAJO_MINERO          5

#define RUTA_PUNTO_A            0   /* ir a recoger */
#define RUTA_PUNTO_B            1   /* ir a entregar */

#define CARGA_MAXIMA            8

/* ------------------------- Tipos de vehiculo ---------------------------- */
#define VEH_LIBRE               0
#define VEH_PROPIO              1
#define VEH_PRUEBA              2
#define VEH_TRABAJO             3
#define VEH_EXHIBICION          4

/* ------------------------- Niveles de administrador --------------------- */
#define ADMIN_MAX               5
#define NIVEL_AYUDANTE          1
#define NIVEL_MODERADOR         2
#define NIVEL_ADMIN             3
#define NIVEL_JEFE              4
#define NIVEL_DUENO             5

/* ------------------------- Puntos de interes (verificados) -------------- */
#define HOSPITAL_X              2033.1270
#define HOSPITAL_Y              (-1432.2743)
#define HOSPITAL_Z              17.2845
#define HOSPITAL_A              180.0169

#define DEPO_TAXI_X             1755.0000
#define DEPO_TAXI_Y             (-1852.0000)
#define DEPO_TAXI_Z             13.3000
#define DEPO_TAXI_A             270.0

#define DEPO_CAMION_X           2264.7073
#define DEPO_CAMION_Y           (-2335.1189)
#define DEPO_CAMION_Z           13.9838
#define DEPO_CAMION_A           314.5604

#define DEPO_BASURA_X           2189.0393
#define DEPO_BASURA_Y           (-2649.3572)
#define DEPO_BASURA_Z           13.9833
#define DEPO_BASURA_A           266.7652

#define DEPO_TALLER_X           2510.2681
#define DEPO_TALLER_Y           (-2629.5205)
#define DEPO_TALLER_Z           13.5251
#define DEPO_TALLER_A           88.6646

#define DEPO_CORREO_X           1235.2196
#define DEPO_CORREO_Y           (-1608.6111)
#define DEPO_CORREO_Z           13.5469
#define DEPO_CORREO_A           181.2655

#define DEPO_MINA_X             2635.2407
#define DEPO_MINA_Y             848.0072
#define DEPO_MINA_Z             6.7986
#define DEPO_MINA_A             311.1720

#define LICENCIAS_X             1508.6849
#define LICENCIAS_Y             (-1059.0846)
#define LICENCIAS_Z             25.0625
#define LICENCIAS_A             1.8058

/* ==========================================================================
 *  ENUMS
 * ========================================================================== */

enum E_ESTADO
{
    ESTADO_NINGUNO = 0,
    ESTADO_LOGIN,
    ESTADO_REGISTRO
};

enum E_JUGADOR
{
    /* identificacion */
    pNombre[LONG_USUARIO],
    pCuenta[LONG_USUARIO],
    pClaveTemp[64],
    pHash[65],
    pSalt[17],
    pID,
    E_ESTADO:pEstado,
    pIntentos,
    pToken,
    bool:pLogueado,
    bool:pConectado,
    /* datos guardados */
    pAdmin,
    pDinero,
    pBanco,
    pPuntaje,
    pMuertes,
    pAsesinatos,
    pTrabajo,
    pTrabajoNivel,
    pTrabajoExp,
    pTrabajoGanado,
    pSkin,
    pLicencia,
    pInterior,
    pMundo,
    Float:pX,
    Float:pY,
    Float:pZ,
    Float:pAngulo,
    Float:pSalud,
    Float:pChaleco,
    pColor,
    pTiempo,
    pArmas[LONG_ARMA],
    /* estado en juego */
    pUltimoCmd,
    pComandos,
    pUltimoTexto,
    pMuteHasta,
    pFreezeHasta,
    pMuertoHasta,
    bool:pEsperandoMuerte,
    pVehTrabajo,
    pVehPrueba,
    pPruebaHasta,
    pFase,
    pPunto,
    pCarga,
    pGanancia,
    bool:pTrabajando,
    pTiempoConexion,
    pUltimoSueldo,
    pAdminSeleccionado,
    pVehSeleccionado,
    pCatalogoSeleccionado,
    pTrabajoSeleccionado,
    pConcesionario,
    pAccionBanco
};

enum E_VEHICULO
{
    vID,
    vDB,
    vTipo,
    vPropietario[LONG_USUARIO],
    vJugador,
    vModelo,
    vColor1,
    vColor2,
    vPlaca[LONG_PLACA],
    Float:vKm,
    Float:vSalud,
    Float:vCombustible,
    Float:vPosX,
    Float:vPosY,
    Float:vPosZ,
    Float:vAngulo,
    Float:vPrevX,
    Float:vPrevY,
    Float:vPrevZ,
    vCerrado,
    vBloqueado,
    vInterior,
    vMundo
};

enum E_TRABAJO_INFO
{
    trNombre[24],
    trDesc[96],
    trVehiculo,
    trSkin,
    trPago,
    trTipo,
    trColor1,
    trColor2,
    Float:trX,
    Float:trY,
    Float:trZ,
    Float:trA
};

enum E_ASISTENCIA
{
    asActiva,
    asJugador,
    asNombre[LONG_USUARIO],
    Float:asX,
    Float:asY,
    Float:asZ
};

enum E_CONCESIONARIO
{
    cnNombre[32],
    Float:cnX,
    Float:cnY,
    Float:cnZ,
    Float:cnA,
    cnPickup,
    cnExhibicion
};

enum E_REPORTE
{
    rpActiva,
    rpDe,
    rpDeNombre[LONG_USUARIO],
    rpContra,
    rpContraNombre[LONG_USUARIO],
    rpRazon[MAX_REPORTE_LEN]
};

/* ==========================================================================
 *  VARIABLES GLOBALES
 * ========================================================================== */

new Jugador[MAX_PLAYERS][E_JUGADOR];
new Vehiculo[MAX_VEH_PROPIOS][E_VEHICULO];
new Asistencia[MAX_ASISTENCIAS][E_ASISTENCIA];
new Reporte[MAX_PLAYERS][E_REPORTE];
new gUltimoAvisoAsistencia[MAX_PLAYERS];

new MySQL:DB;
new bool:gDBActiva = false;
new gJugadoresLogueados = 0;
new gTick = 0;

new Text:tdLogo;
new Text:tdPanel;
new Text:tdTitulo;
new Text:tdSubtitulo;
new Text:tdInfo;
new Text:tdPie;
new Text:tdServidor;
new Text:tdTrabajo;

new gPickupLicencias;
new gPickupTrabajos;

new gTimerSueldo;
new gTimerGuardado;
new gTimerTrabajo;

/* ------------------------- Tabla de trabajos ---------------------------- */

new Trabajo[MAX_TRABAJOS][E_TRABAJO_INFO] =
{
    {
        "Taxista", "Lleva pasajeros por toda la ciudad. Recoge y entrega.",
        420, 255, 120, 0, 6, 1,
        DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z, DEPO_TAXI_A
    },
    {
        "Camionero", "Transporta mercaderia entre ciudades y depositos.",
        515, 206, 220, 0, 1, 1,
        DEPO_CAMION_X, DEPO_CAMION_Y, DEPO_CAMION_Z, DEPO_CAMION_A
    },
    {
        "Basurero", "Recoge la basura de la ciudad y llevala al deposito.",
        408, 274, 140, 1, 26, 26,
        DEPO_BASURA_X, DEPO_BASURA_Y, DEPO_BASURA_Z, DEPO_BASURA_A
    },
    {
        "Mecanico", "Atiende pedidos de /asistencia y repara vehiculos.",
        525, 265, 260, 2, 17, 20,
        DEPO_TALLER_X, DEPO_TALLER_Y, DEPO_TALLER_Z, DEPO_TALLER_A
    },
    {
        "Repartidor", "Reparte pedidos del comercio local en moto.",
        462, 155, 2, 0, 53, 61,
        DEPO_CORREO_X, DEPO_CORREO_Y, DEPO_CORREO_Z, DEPO_CORREO_A
    },
    {
        "Minero", "Extrae mineral en la cantera y vende en el deposito.",
        478, 180, 4, 1, 1, 1,
        DEPO_MINA_X, DEPO_MINA_Y, DEPO_MINA_Z, DEPO_MINA_A
    }
};

/* ------------------------- Catalogo del concesionario ------------------- */

#define MAX_CATALOGO 24

new const gCatModelo[MAX_CATALOGO] =
{
    410, 436, 401, 518, 496, 546, 516, 527, 551, 466,
    405, 533, 560, 602, 480, 562, 541, 451, 506, 411,
    402, 522, 462, 409
};

new const gCatPrecio[MAX_CATALOGO] =
{
     9000, 11000, 14000, 16000, 18000, 20000, 21000, 23000, 25000, 26000,
    35000, 42000, 48000, 70000, 90000, 78000, 150000, 140000, 190000, 220000,
    65000, 95000,  6500, 150000
};

new const gCatNombre[MAX_CATALOGO][24] =
{
    "Manana", "Previon", "Bravura", "Buccaneer", "Blista Compact",
    "Intruder", "Nebula", "Cadrona", "Merit", "Glendale",
    "Sentinel", "Feltzer", "Sultan", "Alpha", "Comet",
    "Elegy", "Bullet", "Turismo", "Super GT", "Infernus",
    "Buffalo", "NRG-500", "Faggio", "Stretch"
};

/* ------------------------- Concesionarios ------------------------------- */

#define MAX_CONCESIONARIOS 2

new Concesionario[MAX_CONCESIONARIOS][E_CONCESIONARIO] =
{
    {
        "Concesionario El Corona",
        1786.0000, -1894.0000, 13.0000, 90.0, 0, 0
    },
    {
        "Concesionario Auto Bahn",
        2150.0000, 1420.0000, 10.8000, 180.0, 0, 0
    }
};

/* ------------------------- Skins iniciales ------------------------------ */

new const gSkinsCiudadano[] =
{
    0, 1, 2, 7, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27,
    28, 29, 30, 32, 33, 34, 35, 36, 37, 43, 44, 45, 46, 47, 48, 49, 50,
    51, 52, 57, 58, 59, 60, 61, 62, 66, 67, 68, 70, 71, 72, 73, 75, 78,
    79, 80, 81, 82, 83, 84, 94, 95, 96, 97, 98, 99, 101, 102, 103, 104,
    105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118,
    120, 121, 122, 123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133
};

/* ------------------------- Puntos de los trabajos ----------------------- */

new const Float:gPuntosTaxi[][3] =
{
    {2495.0720, -1687.5278, 13.5150},
    {1219.0851, -1812.8058, 16.5938},
    {1654.7091, -1656.8516, 22.5156},
    {2015.3630, -1717.2535, 13.5547},
    {1751.1097, -2106.4529, 13.5469},
    {2652.6418, -1989.9175, 13.9988},
    {2689.5203, -1695.9354, 10.0517},
    {2807.9282, -1176.8883, 25.3805},
    {1830.1359, -1092.1849, 23.8656},
    {2232.1309, -1159.5679, 25.8906},
    {2215.5181, -2627.8174, 13.5469},
    {1508.6849, -1059.0846, 25.0625}
};

new const Float:gPuntosCamion[][3] =
{
    {2612.2107, -2198.1665, 13.9835},
    {2845.6104, 1288.1444, 11.3906},
    {1673.2345, 1316.1067, 10.8203},
    {2697.4717, 856.4916, 9.8360},
    {-237.9596, 2595.8259, 62.2231},
    {287.4403, -53.5151, 1.3217},
    {-1954.9982, 141.8080, 27.1747},
    {2311.9609, 2763.3215, 10.8880},
    {2790.0000, -2400.0000, 13.6000},
    {1049.3367, 2135.9788, 10.8916}
};

new const Float:gPuntosBasura[][3] =
{
    {2306.8252, -1675.4340, 13.9221},
    {2388.1003, -1279.8933, 25.1291},
    {2481.1885, -1536.7186, 24.1467},
    {2191.8403, -1455.8251, 25.5391},
    {1235.2196, -1608.6111, 13.5469},
    {1133.8237, -1272.1558, 13.5469},
    {590.4648, -1252.2269, 18.2116},
    {477.6021, -1496.6207, 20.4345},
    {1240.3170, -2036.6886, 59.9575},
    {2552.5417, -958.0850, 82.6345}
};

new const Float:gPuntosReparto[][3] =
{
    {1421.0819, -885.3383, 50.6531},
    {911.9332, -1232.6490, 16.9766},
    {842.5260, -1007.7679, 28.4185},
    {327.8443, -1809.2729, 4.5733},
    {1299.1859, -801.4249, 84.1406},
    {255.4621, -1366.3256, 53.1094},
    {281.5446, -1261.4562, 73.9319},
    {790.1918, -839.8533, 60.6328},
    {1219.0851, -1812.8058, 16.5938},
    {2104.0000, -1806.0000, 13.5000}
};

new const Float:gPuntosMina[][3] =
{
    {2707.1851, 822.1658, 10.7179},
    {2707.0010, 908.6336, 10.8980},
    {2840.3525, 994.4778, 11.3743},
    {2630.1240, 851.0532, 6.9725},
    {1645.1521, 740.4365, 11.4446},
    {2697.4717, 856.4916, 9.8360},
    {2760.0000, 900.0000, 10.5000},
    {2660.0000, 790.0000, 8.0000}
};

/* ==========================================================================
 *  PROTOTIPOS (forwards)
 * ========================================================================== */

/* callbacks de SA-MP */
forward OnGameModeInit();
forward OnGameModeExit();
forward OnPlayerConnect(playerid);
forward OnPlayerDisconnect(playerid, reason);
forward OnPlayerSpawn(playerid);
forward OnPlayerDeath(playerid, killerid, reason);
forward OnPlayerRequestClass(playerid, classid);
forward OnPlayerRequestSpawn(playerid);
forward OnPlayerCommandText(playerid, cmdtext[]);
forward OnPlayerText(playerid, text[]);
forward OnPlayerEnterCheckpoint(playerid);
forward OnPlayerPickUpPickup(playerid, pickupid);
forward OnPlayerStateChange(playerid, newstate, oldstate);
forward OnVehicleDeath(vehicleid, killerid);
forward OnDialogResponse(playerid, dialogid, response, listitem, inputtext[]);

/* callbacks del plugin MySQL */
forward OnQueryError(errorid, const error[], const callback[], const query[], MySQL:handle);

/* callbacks propios (queries) */
forward CB_CrearTablas();
forward CB_VerificarBaneos(playerid, token);
forward CB_CargarCuenta(playerid, token);
forward CB_ExisteCuenta(playerid, token);
forward CB_CrearCuenta(playerid, token);
forward CB_CargarVehiculos(playerid, token);
forward CB_VehiculoCreado(playerid, token, modelo_item, precio);
forward CB_EliminarVehiculo(playerid, token, vehiculo_id);

/* timers */
forward TiempoLoginExpirado(playerid, token);
forward TimerChequePago();
forward TimerGuardadoGlobal();
forward TimerTrabajos();
forward TimerRevivir(playerid, token);
forward TimerPruebaTerminada(playerid, token, vehiculo);
forward TimerMensajeBienvenida(playerid, token);

/* funciones */
forward CrearTablas();
forward CrearInterfaz();
forward CrearPuntosInteres();
forward CrearExhibicion();
forward BloquearVehiculo(vehiculo, bool:estado);
forward VerificarAsistencias(playerid);
forward ResetearJugador(playerid);
forward IniciarSesion(playerid);
forward MostrarDialogoMenu(playerid);
forward MostrarDialogoUsuario(playerid);
forward MostrarDialogoClave(playerid);
forward MostrarDialogoClave2(playerid);
forward MostrarUIInicio(playerid);
forward OcultarUIInicio(playerid);
forward GuardarJugador(playerid, bool:silencioso);
forward GuardarArmas(playerid);
forward DarArmasGuardadas(playerid);
forward LeerNumero(const texto[], &indice);
forward GuardarVehiculo(indice);
forward GenerarSalt(dest[], longitud);
forward HashClave(const clave[], const salt[], dest[]);
forward SHA256_Hex(const datos[], longitud, dest[]);
forward SHA256_Inicio();
forward SHA256_Actualizar(const datos[], longitud);
forward SHA256_Final(dest[]);
forward SHA256_Bloque(const bloque[]);
forward CargarVehiculosJugador(playerid);
forward DestruirVehiculosJugador(playerid);
forward IndiceVehiculo(vehicleid);
forward RegistrarVehiculoDB(playerid, item, concesionario);
forward MostrarCatalogo(playerid);
forward ComprarVehiculo(playerid, item);
forward GenerarPlaca(dest[]);
forward DarTrabajo(playerid, trabajo);
forward TerminarTrabajo(playerid, bool:mensaje);
forward SiguientePuntoTrabajo(playerid);
forward PagarTrabajo(playerid, cantidad, const motivo[]);
forward CantidadPuntos(trabajo);
forward ObtenerPunto(trabajo, indice, &Float:x, &Float:y, &Float:z);
forward EsJugadorMecanico(playerid);
forward NuevaAsistencia(playerid);
forward CrearVehiculoTrabajo(playerid);
forward LiberarSlotVehiculo(indice);
forward RegistrarVehiculoTemporal(vehiculo, tipo, jugador, modelo);
forward DetallesTrabajo(playerid);
forward TimerVehiculoTrabajo(playerid, token);
forward BuscarAsistenciaLibre();
forward BuscarSlotVehiculoLibre();
forward SlotVehiculoPorNumero(playerid, numero);
forward AcumularKilometros(playerid);
forward NombreModelo(modelo, dest[], longitud);
forward ValorModelo(modelo);
forward MostrarAsistencias(playerid);
forward EliminarAsistencia(indice);
forward EnviarMensajeTrabajo(const mensaje[], color);
forward MostrarAyuda(playerid);
forward MostrarDialogoTrabajos(playerid);
forward MostrarDialogoVehiculos(playerid);
forward MostrarDialogoAdmin(playerid);
forward MostrarDialogoBanco(playerid);
forward DarDinero(playerid, cantidad);
forward QuitarDinero(playerid, cantidad);
forward FormatearDinero(cantidad, dest[], longitud);
forward EnviarAdmin(const mensaje[], color);
forward EnviarCercanos(playerid, const mensaje[], color, Float:rango, Float:px, Float:py, Float:pz);
forward TiempoTexto(segundos, dest[], longitud);
forward FechaHoraActual(dest[], longitud);
forward CaracterPermitido(caracter);
forward ComandosAdmin(playerid, const cmd[], const params[]);
forward RepararAsistencia(playerid);
forward DialogosDeJuego(playerid, dialogid, response, listitem, inputtext[]);
forward EliminarAsistenciasJugador(playerid);
forward ChequeDePago();
forward LeerParametro(const texto[], &indice, dest[], longitud);
forward Float:DistanciaPuntos(Float:ax, Float:ay, Float:az, Float:bx, Float:by, Float:bz);
forward EsConcesionarioCercano(playerid, &indice);
forward ContarVehiculosJugador(playerid);
forward VenderVehiculo(playerid, indice);
forward MostrarInfoVehiculo(playerid, indice);
forward ProbarVehiculo(playerid, item);
forward DevolverVehiculoPrueba(playerid);
forward ToggleParteVehiculo(playerid, parte);
forward BanearJugador(adminid, jugadorid, const razon[], horas);
forward Desbanear(adminid, const cuenta[]);
forward MostrarDialogoReportes(playerid);
forward CB_Desbanear(adminid, token, const cuenta[]);
forward JugadorIDPorFila(fila);
forward NivelAdminNombreCorto(nivel, dest[], longitud);
forward NivelAdminNombre(nivel, dest[], longitud);
forward EsAdmin(playerid, nivel);
forward RegistrarAdmin(const usuario[], const accion[], const detalle[]);
forward ObtenerIDPorNombre(const nombre[]);
forward ObtenerObjetivo(const texto[]);
forward JugadoresOnline(dest[], longitud);
forward NombreSeguro(const nombre[]);
forward CuentaValida(const cuenta[]);
forward TokenValido(playerid, token);
forward ExtraerComando(const texto[], &indice);
forward RestoComando(const texto[], indice, dest[], longitud);
forward ColorAleatorio();
forward AplicarSkin(playerid);
forward SincronizarDinero(playerid);
forward MostrarEstadoTrabajo(playerid);
forward EstacionarVehiculo(playerid);

/* ==========================================================================
 *  02. INICIO DEL SERVIDOR, BASE DE DATOS, TEXTDRAWS Y TIMERS
 * ========================================================================== */

main()
{
    print("\n");
    print("---------------------------------------------");
    print("  XatuRP Roleplay - cargando gamemode...");
    printf("  Version %s", VERSION_GM);
    print("---------------------------------------------\n");
}

public OnGameModeInit()
{
    SetGameModeText(NOMBRE_LARGO);
    ShowPlayerMarkers(0);
    ShowNameTags(1);
    AllowAdminTeleport(0);
    AllowInteriorWeapons(1);
    DisableInteriorEnterExits();
    EnableStuntBonusForAll(0);
    EnableZoneNames(0);
    UsePlayerPedAnims();
    ManualVehicleEngineAndLights();
    SetNameTagDrawDistance(20.0);

    /* Clases: solo se usan para la pantalla de seleccion (se spawnea a mano) */
    AddPlayerClass(298, DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z, DEPO_TAXI_A, 0, 0, 0, 0, 0, 0);
    AddPlayerClass(299, DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z, DEPO_TAXI_A, 0, 0, 0, 0, 0, 0);
    AddPlayerClass(2,   DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z, DEPO_TAXI_A, 0, 0, 0, 0, 0, 0);

    CrearInterfaz();
    CrearPuntosInteres();
    CrearExhibicion();

    /* --------------------- conexion MySQL --------------------- */
    mysql_log(ERROR | WARNING);

    new MySQLOpt:opciones = mysql_init_options();
    mysql_set_option(opciones, SERVER_PORT, 3306);
    mysql_set_option(opciones, AUTO_RECONNECT, 1);

    DB = mysql_connect(DB_HOST, DB_USER, DB_PASS, DB_NAME, opciones);

    if(DB == MYSQL_INVALID_HANDLE)
    {
        print("[XatuRP] ERROR: no se pudo conectar a MySQL. Revisa DB_HOST/DB_USER/DB_PASS/DB_NAME.");
        print("[XatuRP] Los jugadores no podran iniciar sesion hasta que la base de datos este disponible.");
    }
    else
    {
        mysql_set_charset("utf8", DB);
        print("[XatuRP] Conexion a MySQL establecida. Creando tablas...");
        CrearTablas();
    }

    /* --------------------- timers globales --------------------- */
    gTimerSueldo   = SetTimer("TimerChequePago",   TIEMPO_SUELDO * 1000, true);
    gTimerGuardado = SetTimer("TimerGuardadoGlobal", TIEMPO_GUARDADO * 1000, true);
    gTimerTrabajo  = SetTimer("TimerTrabajos",     INTERVALO_TRABAJO, true);

    printf("[XatuRP] Gamemode %s iniciado correctamente.", VERSION_GM);
    return 1;
}

public OnGameModeExit()
{
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(Jugador[i][pConectado] && Jugador[i][pLogueado]) GuardarJugador(i, true);
    }

    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vID] != 0) GuardarVehiculo(i);
    }

    KillTimer(gTimerSueldo);
    KillTimer(gTimerGuardado);
    KillTimer(gTimerTrabajo);

    if(DB != MYSQL_INVALID_HANDLE) mysql_close(DB);
    gDBActiva = false;

    print("[XatuRP] Gamemode finalizado, datos guardados.");
    return 1;
}

public OnQueryError(errorid, const error[], const callback[], const query[], MySQL:handle)
{
    printf("[XatuRP][MySQL] Error %d: %s", errorid, error);
    printf("[XatuRP][MySQL] Callback: %s", callback);
    printf("[XatuRP][MySQL] Query: %s", query);
    #pragma unused handle
    return 1;
}

/* --------------------------------------------------------------------------
 *  Tablas (se crean solas la primera vez)
 * ------------------------------------------------------------------------ */

CrearTablas()
{
    new query[1600];

    strcat(query, "CREATE TABLE IF NOT EXISTS `jugadores` (");
    strcat(query, "`id` INT(11) NOT NULL AUTO_INCREMENT,");
    strcat(query, "`usuario` VARCHAR(24) NOT NULL,");
    strcat(query, "`password` VARCHAR(64) NOT NULL,");
    strcat(query, "`salt` VARCHAR(16) NOT NULL,");
    strcat(query, "`nivel_admin` INT(2) NOT NULL DEFAULT 0,");
    strcat(query, "`dinero` INT(11) NOT NULL DEFAULT 1500,");
    strcat(query, "`banco` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`puntaje` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`muertes` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`asesinatos` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`trabajo` INT(3) NOT NULL DEFAULT -1,");
    strcat(query, "`trabajo_nivel` INT(3) NOT NULL DEFAULT 1,");
    strcat(query, "`trabajo_exp` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`trabajo_ganado` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`skin` INT(4) NOT NULL DEFAULT 298,");
    strcat(query, "`licencia` INT(1) NOT NULL DEFAULT 0,");
    strcat(query, "`interior` INT(3) NOT NULL DEFAULT 0,");
    strcat(query, "`mundo` INT(6) NOT NULL DEFAULT 0,");
    strcat(query, "`pos_x` FLOAT NOT NULL DEFAULT 1755.0,");
    strcat(query, "`pos_y` FLOAT NOT NULL DEFAULT -1852.0,");
    strcat(query, "`pos_z` FLOAT NOT NULL DEFAULT 13.3,");
    strcat(query, "`angulo` FLOAT NOT NULL DEFAULT 270.0,");
    strcat(query, "`salud` FLOAT NOT NULL DEFAULT 100.0,");
    strcat(query, "`chaleco` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`color` INT(11) NOT NULL DEFAULT -1,");
    strcat(query, "`tiempo` INT(11) NOT NULL DEFAULT 0,");
    strcat(query, "`armas` VARCHAR(255) NOT NULL DEFAULT '',");
    strcat(query, "`ultimo_ingreso` VARCHAR(32) NOT NULL DEFAULT '',");
    strcat(query, "`registro_ip` VARCHAR(24) NOT NULL DEFAULT '',");
    strcat(query, "`baneado` INT(1) NOT NULL DEFAULT 0,");
    strcat(query, "PRIMARY KEY (`id`), UNIQUE KEY `usuario` (`usuario`)");
    strcat(query, ") ENGINE=InnoDB DEFAULT CHARSET=utf8");
    mysql_pquery(DB, query, "", "");

    query[0] = EOS;
    strcat(query, "CREATE TABLE IF NOT EXISTS `vehiculos` (");
    strcat(query, "`id` INT(11) NOT NULL AUTO_INCREMENT,");
    strcat(query, "`propietario` VARCHAR(24) NOT NULL,");
    strcat(query, "`modelo` INT(4) NOT NULL,");
    strcat(query, "`color1` INT(4) NOT NULL DEFAULT 1,");
    strcat(query, "`color2` INT(4) NOT NULL DEFAULT 1,");
    strcat(query, "`placa` VARCHAR(16) NOT NULL DEFAULT '',");
    strcat(query, "`km` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`salud` FLOAT NOT NULL DEFAULT 1000.0,");
    strcat(query, "`combustible` FLOAT NOT NULL DEFAULT 100.0,");
    strcat(query, "`interior` INT(3) NOT NULL DEFAULT 0,");
    strcat(query, "`mundo` INT(6) NOT NULL DEFAULT 0,");
    strcat(query, "`pos_x` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`pos_y` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`pos_z` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`angulo` FLOAT NOT NULL DEFAULT 0.0,");
    strcat(query, "`cerrado` INT(1) NOT NULL DEFAULT 0,");
    strcat(query, "`bloqueado` INT(1) NOT NULL DEFAULT 0,");
    strcat(query, "PRIMARY KEY (`id`), KEY `idx_propietario` (`propietario`)");
    strcat(query, ") ENGINE=InnoDB DEFAULT CHARSET=utf8");
    mysql_pquery(DB, query, "", "");

    query[0] = EOS;
    strcat(query, "CREATE TABLE IF NOT EXISTS `baneos` (");
    strcat(query, "`id` INT(11) NOT NULL AUTO_INCREMENT,");
    strcat(query, "`usuario` VARCHAR(24) NOT NULL,");
    strcat(query, "`ip` VARCHAR(24) NOT NULL,");
    strcat(query, "`admin` VARCHAR(24) NOT NULL,");
    strcat(query, "`razon` VARCHAR(128) NOT NULL,");
    strcat(query, "`expira` DATETIME NOT NULL,");
    strcat(query, "`fecha` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,");
    strcat(query, "PRIMARY KEY (`id`), KEY `idx_usuario` (`usuario`)");
    strcat(query, ") ENGINE=InnoDB DEFAULT CHARSET=utf8");
    mysql_pquery(DB, query, "", "");

    query[0] = EOS;
    strcat(query, "CREATE TABLE IF NOT EXISTS `registros` (");
    strcat(query, "`id` INT(11) NOT NULL AUTO_INCREMENT,");
    strcat(query, "`usuario` VARCHAR(24) NOT NULL,");
    strcat(query, "`accion` VARCHAR(32) NOT NULL,");
    strcat(query, "`detalle` VARCHAR(255) NOT NULL,");
    strcat(query, "`fecha` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,");
    strcat(query, "PRIMARY KEY (`id`)");
    strcat(query, ") ENGINE=InnoDB DEFAULT CHARSET=utf8");
    mysql_pquery(DB, query, "CB_CrearTablas", "");

    return 1;
}

public CB_CrearTablas()
{
    gDBActiva = true;
    print("[XatuRP] Tablas listas. La base de datos esta operativa.");
    return 1;
}

/* --------------------------------------------------------------------------
 *  Interfaz (TextDraws)
 * ------------------------------------------------------------------------ */

CrearInterfaz()
{
    tdPanel = TextDrawCreate(150.000000, 150.000000, "_");
    TextDrawUseBox(tdPanel, 1);
    TextDrawBoxColor(tdPanel, 0x0A0A14E6);
    TextDrawLetterSize(tdPanel, 0.000000, 15.400000);
    TextDrawTextSize(tdPanel, 490.000000, 0.000000);

    tdLogo = TextDrawCreate(320.000000, 96.000000, "XATU~g~RP");
    TextDrawAlignment(tdLogo, 2);
    TextDrawLetterSize(tdLogo, 1.300000, 6.200000);
    TextDrawColor(tdLogo, 0xFFFFFFFF);
    TextDrawSetShadow(tdLogo, 0);
    TextDrawSetOutline(tdLogo, 3);
    TextDrawFont(tdLogo, 1);

    new bufTexto[96];
    format(bufTexto, sizeof(bufTexto), "Bienvenido a %s", NOMBRE_SERVIDOR);
    tdTitulo = TextDrawCreate(320.000000, 162.000000, bufTexto);
    TextDrawAlignment(tdTitulo, 2);
    TextDrawLetterSize(tdTitulo, 0.320000, 1.400000);
    TextDrawColor(tdTitulo, 0x33CCFFAA);
    TextDrawFont(tdTitulo, 2);
    TextDrawSetShadow(tdTitulo, 1);

    format(bufTexto, sizeof(bufTexto), "Roleplay serio en espanol ~n~version %s", VERSION_GM);
    tdSubtitulo = TextDrawCreate(320.000000, 184.000000, bufTexto);
    TextDrawAlignment(tdSubtitulo, 2);
    TextDrawLetterSize(tdSubtitulo, 0.220000, 1.000000);
    TextDrawColor(tdSubtitulo, 0xBBBBBBFF);
    TextDrawFont(tdSubtitulo, 1);

    new textoInfo[256];
    format(textoInfo, sizeof(textoInfo), "Inicia sesion con tu cuenta o crea una nueva.~n~Recuerda tu contrasenia: no hay forma de recuperarla.~n~~n~Comandos basicos: ~g~/ayuda ~w~/trabajos ~w~/banco ~w~/comprar");
    tdInfo = TextDrawCreate(320.000000, 224.000000, textoInfo);
    TextDrawAlignment(tdInfo, 2);
    TextDrawLetterSize(tdInfo, 0.200000, 1.000000);
    TextDrawColor(tdInfo, 0xDDDDDDFF);
    TextDrawFont(tdInfo, 1);

    tdPie = TextDrawCreate(320.000000, 300.000000, "Escribe ~y~/salir ~w~si necesitas desconectarte");
    TextDrawAlignment(tdPie, 2);
    TextDrawLetterSize(tdPie, 0.180000, 0.900000);
    TextDrawColor(tdPie, 0x888888FF);
    TextDrawFont(tdPie, 1);

    format(bufTexto, sizeof(bufTexto), "%s ~w~|~g~ Roleplay", NOMBRE_SERVIDOR);
    tdServidor = TextDrawCreate(8.000000, 8.000000, bufTexto);
    TextDrawLetterSize(tdServidor, 0.200000, 1.000000);
    TextDrawColor(tdServidor, 0xFFCC00AA);
    TextDrawFont(tdServidor, 1);
    TextDrawSetShadow(tdServidor, 1);

    tdTrabajo = TextDrawCreate(320.000000, 400.000000, " ");
    TextDrawAlignment(tdTrabajo, 2);
    TextDrawLetterSize(tdTrabajo, 0.220000, 1.100000);
    TextDrawColor(tdTrabajo, 0xFF9933FF);
    TextDrawFont(tdTrabajo, 2);
    TextDrawSetShadow(tdTrabajo, 1);

    return 1;
}

MostrarUIInicio(playerid)
{
    TextDrawShowForPlayer(playerid, tdPanel);
    TextDrawShowForPlayer(playerid, tdLogo);
    TextDrawShowForPlayer(playerid, tdTitulo);
    TextDrawShowForPlayer(playerid, tdSubtitulo);
    TextDrawShowForPlayer(playerid, tdInfo);
    TextDrawShowForPlayer(playerid, tdPie);
    return 1;
}

OcultarUIInicio(playerid)
{
    TextDrawHideForPlayer(playerid, tdPanel);
    TextDrawHideForPlayer(playerid, tdLogo);
    TextDrawHideForPlayer(playerid, tdTitulo);
    TextDrawHideForPlayer(playerid, tdSubtitulo);
    TextDrawHideForPlayer(playerid, tdInfo);
    TextDrawHideForPlayer(playerid, tdPie);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Puntos de interes del mapa (pickups y etiquetas)
 * ------------------------------------------------------------------------ */

CrearPuntosInteres()
{
    for(new i = 0; i < MAX_CONCESIONARIOS; i++)
    {
        Concesionario[i][cnPickup] = CreatePickup(1274, 2,
            Concesionario[i][cnX], Concesionario[i][cnY], Concesionario[i][cnZ], 0);

        new texto[128];
        format(texto, sizeof(texto), "{FFCC00}%s{FFFFFF}\nUsa {00FF00}/comprar{FFFFFF} para ver el catalogo\nUsa {00FF00}/probar{FFFFFF} para una prueba de manejo",
            Concesionario[i][cnNombre]);
        Create3DTextLabel(texto, 0xFFFFFFFF,
            Concesionario[i][cnX], Concesionario[i][cnY], Concesionario[i][cnZ] + 1.0, 25.0, 0, 0);
    }

    gPickupTrabajos = CreatePickup(1239, 2, DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z, 0);
    Create3DTextLabel("{FFCC00}Central de Trabajos{FFFFFF}\nUsa {00FF00}/trabajos{FFFFFF} para empezar a ganar dinero",
        0xFFFFFFFF, DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z + 1.0, 25.0, 0, 0);

    gPickupLicencias = CreatePickup(1272, 2, LICENCIAS_X, LICENCIAS_Y, LICENCIAS_Z, 0);
    Create3DTextLabel("{FFCC00}Registro de Licencias{FFFFFF}\nUsa {00FF00}/comprarlicencia{FFFFFF} ($5.000)",
        0xFFFFFFFF, LICENCIAS_X, LICENCIAS_Y, LICENCIAS_Z + 1.0, 25.0, 0, 0);

    Create3DTextLabel("{FFCC00}Taller XatuRP{FFFFFF}\nTrabajo: {00FF00}Mecanico", 0xFFFFFFFF,
        DEPO_TALLER_X, DEPO_TALLER_Y, DEPO_TALLER_Z + 1.0, 20.0, 0, 0);
    Create3DTextLabel("{FFCC00}Cantera XatuRP{FFFFFF}\nTrabajo: {00FF00}Minero", 0xFFFFFFFF,
        DEPO_MINA_X, DEPO_MINA_Y, DEPO_MINA_Z + 1.0, 20.0, 0, 0);
    Create3DTextLabel("{FFCC00}Deposito de Basura{FFFFFF}\nTrabajo: {00FF00}Basurero", 0xFFFFFFFF,
        DEPO_BASURA_X, DEPO_BASURA_Y, DEPO_BASURA_Z + 1.0, 20.0, 0, 0);
    Create3DTextLabel("{FFCC00}Deposito de Carga{FFFFFF}\nTrabajo: {00FF00}Camionero", 0xFFFFFFFF,
        DEPO_CAMION_X, DEPO_CAMION_Y, DEPO_CAMION_Z + 1.0, 20.0, 0, 0);
    Create3DTextLabel("{FFCC00}Repartos XatuRP{FFFFFF}\nTrabajo: {00FF00}Repartidor", 0xFFFFFFFF,
        DEPO_CORREO_X, DEPO_CORREO_Y, DEPO_CORREO_Z + 1.0, 20.0, 0, 0);
    Create3DTextLabel("{00FF00}Hospital General", 0xFFFFFFFF,
        HOSPITAL_X, HOSPITAL_Y, HOSPITAL_Z + 1.0, 20.0, 0, 0);

    return 1;
}

/* --------------------------------------------------------------------------
 *  Vehiculos de exhibicion de los concesionarios
 * ------------------------------------------------------------------------ */

CrearExhibicion()
{
    new indice = 0;

    for(new c = 0; c < MAX_CONCESIONARIOS; c++)
    {
        new creados = 0;

        for(new n = 0; n < 8 && indice < MAX_VEH_PROPIOS; n++)
        {
            new Float:ex = Concesionario[c][cnX] - 14.0 + float(n % 4) * 9.0;
            new Float:ey = Concesionario[c][cnY] - 12.0 + float(n / 4) * 10.0;

            new vid = CreateVehicle(gCatModelo[n], ex, ey, Concesionario[c][cnZ], 0.0, 1, 1, -1);
            if(vid == 0 || vid == INVALID_VEHICLE_ID) continue;

            Vehiculo[indice][vID]         = vid;
            Vehiculo[indice][vTipo]       = VEH_EXHIBICION;
            Vehiculo[indice][vModelo]     = gCatModelo[n];
            Vehiculo[indice][vColor1]     = 1;
            Vehiculo[indice][vColor2]     = 1;
            format(Vehiculo[indice][vPlaca], LONG_PLACA, "MUESTRA");
            format(Vehiculo[indice][vPropietario], LONG_USUARIO, "Concesionario");

            BloquearVehiculo(vid, true);
            SetVehicleNumberPlate(vid, "MUESTRA");
            indice++;
            creados++;
        }

        Concesionario[c][cnExhibicion] = creados;
    }

    printf("[XatuRP] %d vehiculos de exhibicion creados.", indice);
    return 1;
}

BloquearVehiculo(vehiculo, bool:estado)
{
    new engine, lights, alarm, doors, bonnet, boot, objective;
    GetVehicleParamsEx(vehiculo, engine, lights, alarm, doors, bonnet, boot, objective);
    SetVehicleParamsEx(vehiculo, engine, lights, alarm, estado ? VEHICLE_PARAMS_ON : VEHICLE_PARAMS_OFF,
        bonnet, boot, objective);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Timers globales
 * ------------------------------------------------------------------------ */

public TimerChequePago()
{
    ChequeDePago();
    return 1;
}

public TimerGuardadoGlobal()
{
    new guardados = 0;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(Jugador[i][pConectado] && Jugador[i][pLogueado])
        {
            GuardarJugador(i, true);
            guardados++;
        }
    }

    if(guardados > 0) printf("[XatuRP] Guardado automatico: %d jugador(es).", guardados);
    return 1;
}

public TimerTrabajos()
{
    gTick++;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;

        Jugador[i][pTiempoConexion]++;
        Jugador[i][pTiempo]++;

        /* prueba de manejo: aviso cuando queda poco */
        if(Jugador[i][pVehPrueba] != 0)
        {
            new indicePrueba = IndiceVehiculo(Jugador[i][pVehPrueba]);

            if(indicePrueba != -1 && Vehiculo[indicePrueba][vJugador] == i)
            {
                new restantes = Jugador[i][pPruebaHasta] - gTick;

                if(restantes == 60)
                    SendClientMessage(i, C_AVISO, "[Concesionario] Te queda 1 minuto de prueba. Devuelve el vehiculo con /devolver.");
            }
        }

        /* el congelado administrativo expira solo */
        if(Jugador[i][pFreezeHasta] > 0 && gTick >= Jugador[i][pFreezeHasta])
        {
            Jugador[i][pFreezeHasta] = 0;
            TogglePlayerControllable(i, 1);
            SendClientMessage(i, C_AVISO, "[Staff] Tu congelamiento termino, ya puedes moverte.");
        }

        /* mecanicos: revisar pedidos de asistencia cercanos */
        if(EsJugadorMecanico(i)) VerificarAsistencias(i);

        /* kilometraje de los vehiculos propios */
        AcumularKilometros(i);

        /* actualizar el HUD del trabajo */
        if(Jugador[i][pTrabajando]) MostrarEstadoTrabajo(i);
    }

    return 1;
}

public TiempoLoginExpirado(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(Jugador[playerid][pLogueado]) return 1;

    SendClientMessage(playerid, C_ERROR, "[XatuRP] Se acabo el tiempo para iniciar sesion.");
    Kick(playerid);
    return 1;
}

public TimerMensajeBienvenida(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(!Jugador[playerid][pLogueado]) return 1;

    new nombre[32];
    GetPlayerName(playerid, nombre, sizeof(nombre));

    new mensaje[144];
    format(mensaje, sizeof(mensaje), "~w~Bienvenido ~g~%s~w~.~n~~y~%s", nombre, NOMBRE_LARGO);
    GameTextForPlayer(playerid, mensaje, 6000, 3);

    format(mensaje, sizeof(mensaje), "[XatuRP] Conectado como %s. Escribe /ayuda para ver los comandos.", nombre);
    SendClientMessage(playerid, C_INFO, mensaje);
    return 1;
}

/* ==========================================================================
 *  03. CONEXION, LOGIN, REGISTRO, SPAWN, MUERTE Y GUARDADO
 * ========================================================================== */

public OnPlayerConnect(playerid)
{
    ResetearJugador(playerid);

    Jugador[playerid][pConectado] = true;
    Jugador[playerid][pToken]++;
    Jugador[playerid][pTiempoConexion] = 0;

    GetPlayerName(playerid, Jugador[playerid][pNombre], LONG_USUARIO);

    new ip[24];
    GetPlayerIp(playerid, ip, sizeof(ip));

    SetPlayerScore(playerid, 0);
    ResetPlayerMoney(playerid);
    SetPlayerColor(playerid, 0xB4B5B7FF);
    SetPlayerWantedLevel(playerid, 0);

    printf("[XatuRP] %s se conecto (slot %d, ip %s).", Jugador[playerid][pNombre], playerid, ip);

    if(!NombreSeguro(Jugador[playerid][pNombre]))
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Tu nick no es valido. Usa solo letras, numeros, punto, guion bajo o corchetes.");
        Kick(playerid);
        return 1;
    }

    if(!gDBActiva)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] La base de datos no esta disponible en este momento.");
        SendClientMessage(playerid, C_AVISO, "[XatuRP] Vuelve a entrar en unos segundos.");
        SetTimerEx("TiempoLoginExpirado", 5000, false, "ii", playerid, Jugador[playerid][pToken]);
        return 1;
    }

    MostrarUIInicio(playerid);

    new query[320];

    mysql_format(DB, query, sizeof(query),
        "SELECT `id`,`admin`,`razon`,`expira` FROM `baneos` WHERE (`usuario`='%e' OR `ip`='%e') AND `expira` > NOW() LIMIT 1",
        Jugador[playerid][pNombre], ip);
    mysql_tquery(DB, query, "CB_VerificarBaneos", "ii", playerid, Jugador[playerid][pToken]);

    SetTimerEx("TiempoLoginExpirado", TIEMPO_LOGIN * 1000, false, "ii", playerid, Jugador[playerid][pToken]);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    if(!Jugador[playerid][pConectado]) return 1;

    if(Jugador[playerid][pLogueado])
    {
        GuardarJugador(playerid, true);
        DestruirVehiculosJugador(playerid);
        EliminarAsistenciasJugador(playerid);
        gJugadoresLogueados--;

        new mensaje[128];
        format(mensaje, sizeof(mensaje), "[XatuRP] %s se desconecto.", Jugador[playerid][pNombre]);
        SendClientMessageToAll(C_AVISO, mensaje);
    }

    Jugador[playerid][pToken]++;
    Jugador[playerid][pConectado] = false;
    Jugador[playerid][pLogueado] = false;

    #pragma unused reason
    return 1;
}

public OnPlayerRequestClass(playerid, classid)
{
    #pragma unused classid

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    SetPlayerPos(playerid, DEPO_TAXI_X, DEPO_TAXI_Y, DEPO_TAXI_Z);
    SetPlayerFacingAngle(playerid, DEPO_TAXI_A);
    SetPlayerCameraPos(playerid, 1543.8000, -1745.6000, 46.5000);
    SetPlayerCameraLookAt(playerid, 2200.0000, -1500.0000, 20.0000);
    return 1;
}

public OnPlayerRequestSpawn(playerid)
{
    if(!Jugador[playerid][pLogueado])
    {
        MostrarDialogoMenu(playerid);
        return 0;
    }
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if(!Jugador[playerid][pLogueado])
    {
        MostrarDialogoMenu(playerid);
        return 1;
    }

    SetPlayerInterior(playerid, Jugador[playerid][pInterior]);
    SetPlayerVirtualWorld(playerid, Jugador[playerid][pMundo]);
    SetPlayerHealth(playerid, Jugador[playerid][pSalud]);
    SetPlayerArmour(playerid, Jugador[playerid][pChaleco]);
    SetPlayerColor(playerid, Jugador[playerid][pColor]);
    SetPlayerScore(playerid, Jugador[playerid][pPuntaje]);
    SetPlayerWantedLevel(playerid, 0);

    new hora, minuto, segundo;
    gettime(hora, minuto, segundo);
    SetPlayerTime(playerid, hora, minuto);
    TogglePlayerClock(playerid, 1);
    SetPlayerWeather(playerid, 1);

    Jugador[playerid][pEsperandoMuerte] = false;
    return 1;
}

/* --------------------------------------------------------------------------
 *  Verificacion de baneos
 * ------------------------------------------------------------------------ */

public CB_VerificarBaneos(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;

    new filas;
    cache_get_row_count(filas);

    if(filas > 0)
    {
        new razon[128], admin[LONG_USUARIO], expira[32], mensaje[256];

        cache_get_value_name(0, "razon", razon, sizeof(razon));
        cache_get_value_name(0, "admin", admin, sizeof(admin));
        cache_get_value_name(0, "expira", expira, sizeof(expira));

        OcultarUIInicio(playerid);
        format(mensaje, sizeof(mensaje), "[XatuRP] Estas baneado hasta %s.", expira);
        SendClientMessage(playerid, C_ERROR, mensaje);
        format(mensaje, sizeof(mensaje), "[XatuRP] Motivo: %s | Admin: %s", razon, admin);
        SendClientMessage(playerid, C_ERROR, mensaje);
        Kick(playerid);
        return 1;
    }

    MostrarDialogoMenu(playerid);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Dialogos de acceso
 * ------------------------------------------------------------------------ */

MostrarDialogoMenu(playerid)
{
    if(Jugador[playerid][pLogueado]) return 1;

    MostrarUIInicio(playerid);

    new titulo[64];
    format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Acceso", NOMBRE_SERVIDOR);
    ShowPlayerDialog(playerid, DLG_MENU, DIALOG_STYLE_LIST, titulo,
        "{FFFFFF}Iniciar sesion\n{FFFFFF}Crear una cuenta nueva",
        "Aceptar", "Salir");
    return 1;
}

MostrarDialogoUsuario(playerid)
{
    new info[256];
    format(info, sizeof(info), "{FFFFFF}Escribe el nombre de usuario de tu cuenta.\n\n{AAAAAA}El nombre distingue mayusculas de minusculas. Puedes usar letras, numeros, punto, guion bajo y corchetes.");

    new titulo[64];
    format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Cuenta", NOMBRE_SERVIDOR);
    ShowPlayerDialog(playerid, DLG_USUARIO, DIALOG_STYLE_INPUT, titulo, info, "Continuar", "Atras");
    return 1;
}

MostrarDialogoClave(playerid)
{
    new titulo[64], info[192];

    if(Jugador[playerid][pEstado] == ESTADO_REGISTRO)
    {
        format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Crear contrasenia", NOMBRE_SERVIDOR);
        format(info, sizeof(info), "{FFFFFF}Crea una contrasenia para {FFCC00}%s{FFFFFF}.\n\n{AAAAAA}Minimo 6 caracteres. No se muestra mientras escribes.", Jugador[playerid][pCuenta]);
    }
    else
    {
        format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Contrasenia", NOMBRE_SERVIDOR);
        format(info, sizeof(info), "{FFFFFF}Escribe la contrasenia de {FFCC00}%s{FFFFFF}.\n\n{AAAAAA}Intentos restantes: %d", Jugador[playerid][pCuenta], MAX_INTENTOS - Jugador[playerid][pIntentos]);
    }

    ShowPlayerDialog(playerid, DLG_PASSWORD, DIALOG_STYLE_PASSWORD, titulo, info,
        Jugador[playerid][pEstado] == ESTADO_REGISTRO ? "Crear cuenta" : "Entrar", "Atras");
    return 1;
}

MostrarDialogoClave2(playerid)
{
    new titulo[64];
    format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Repite la contrasenia", NOMBRE_SERVIDOR);
    ShowPlayerDialog(playerid, DLG_PASSWORD2, DIALOG_STYLE_PASSWORD, titulo,
        "{FFFFFF}Vuelve a escribir la contrasenia para confirmar.",
        "Crear cuenta", "Atras");
    return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if(!TokenValido(playerid, Jugador[playerid][pToken])) return 1;

    switch(dialogid)
    {
        case DLG_MENU:
        {
            if(Jugador[playerid][pLogueado]) return 1;

            if(!response)
            {
                MostrarDialogoMenu(playerid);
                return 1;
            }

            Jugador[playerid][pEstado] = (listitem == 0) ? ESTADO_LOGIN : ESTADO_REGISTRO;
            MostrarDialogoUsuario(playerid);
            return 1;
        }

        case DLG_USUARIO:
        {
            if(Jugador[playerid][pLogueado]) return 1;

            if(!response)
            {
                MostrarDialogoMenu(playerid);
                return 1;
            }

            if(!CuentaValida(inputtext))
            {
                SendClientMessage(playerid, C_ERROR, "[XatuRP] Cuenta invalida: 3 a 24 caracteres, sin espacios ni simbolos raros.");
                MostrarDialogoUsuario(playerid);
                return 1;
            }

            format(Jugador[playerid][pCuenta], LONG_USUARIO, "%s", inputtext);
            Jugador[playerid][pIntentos] = 0;
            MostrarDialogoClave(playerid);
            return 1;
        }

        case DLG_PASSWORD:
        {
            if(Jugador[playerid][pLogueado]) return 1;

            if(!response)
            {
                MostrarDialogoUsuario(playerid);
                return 1;
            }

            if(strlen(inputtext) < 6 || strlen(inputtext) > 60)
            {
                SendClientMessage(playerid, C_ERROR, "[XatuRP] La contrasenia debe tener entre 6 y 60 caracteres.");
                MostrarDialogoClave(playerid);
                return 1;
            }

            format(Jugador[playerid][pClaveTemp], 64, "%s", inputtext);

            if(Jugador[playerid][pEstado] == ESTADO_REGISTRO)
            {
                MostrarDialogoClave2(playerid);
                return 1;
            }

            new query[256];
            mysql_format(DB, query, sizeof(query),
                "SELECT * FROM `jugadores` WHERE `usuario`='%e' LIMIT 1", Jugador[playerid][pCuenta]);
            mysql_tquery(DB, query, "CB_CargarCuenta", "ii", playerid, Jugador[playerid][pToken]);
            return 1;
        }

        case DLG_PASSWORD2:
        {
            if(Jugador[playerid][pLogueado]) return 1;

            if(!response)
            {
                MostrarDialogoClave(playerid);
                return 1;
            }

            if(strcmp(inputtext, Jugador[playerid][pClaveTemp], false) != 0)
            {
                SendClientMessage(playerid, C_ERROR, "[XatuRP] Las contrasenias no coinciden, intentalo de nuevo.");
                MostrarDialogoClave(playerid);
                return 1;
            }

            new query[256];
            mysql_format(DB, query, sizeof(query),
                "SELECT `id` FROM `jugadores` WHERE `usuario`='%e' LIMIT 1", Jugador[playerid][pCuenta]);
            mysql_tquery(DB, query, "CB_ExisteCuenta", "ii", playerid, Jugador[playerid][pToken]);
            return 1;
        }

        default: DialogosDeJuego(playerid, dialogid, response, listitem, inputtext);
    }

    return 1;
}

/* --------------------------------------------------------------------------
 *  Consultas de la cuenta
 * ------------------------------------------------------------------------ */

public CB_CargarCuenta(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(Jugador[playerid][pLogueado]) return 1;

    new filas;
    cache_get_row_count(filas);

    if(filas == 0)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Esa cuenta no existe. Crea una desde el menu principal.");
        Jugador[playerid][pIntentos]++;

        if(Jugador[playerid][pIntentos] >= MAX_INTENTOS)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Demasiados intentos fallidos.");
            Kick(playerid);
            return 1;
        }

        MostrarDialogoMenu(playerid);
        return 1;
    }

    cache_get_value_name(0, "salt", Jugador[playerid][pSalt], 17);
    cache_get_value_name(0, "password", Jugador[playerid][pHash], 65);

    new hash[65];
    HashClave(Jugador[playerid][pClaveTemp], Jugador[playerid][pSalt], hash);

    if(strcmp(hash, Jugador[playerid][pHash], false) != 0)
    {
        Jugador[playerid][pIntentos]++;

        new mensaje[128];
        format(mensaje, sizeof(mensaje), "[XatuRP] Contrasenia incorrecta. Intentos restantes: %d",
            MAX_INTENTOS - Jugador[playerid][pIntentos]);
        SendClientMessage(playerid, C_ERROR, mensaje);

        if(Jugador[playerid][pIntentos] >= MAX_INTENTOS)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Demasiados intentos fallidos, desconectando.");
            Kick(playerid);
            return 1;
        }

        MostrarDialogoClave(playerid);
        return 1;
    }

    /* ---- contrasenia correcta: cargar todos los datos ---- */
    cache_get_value_name_int(0, "id", Jugador[playerid][pID]);
    cache_get_value_name_int(0, "nivel_admin", Jugador[playerid][pAdmin]);
    cache_get_value_name_int(0, "dinero", Jugador[playerid][pDinero]);
    cache_get_value_name_int(0, "banco", Jugador[playerid][pBanco]);
    cache_get_value_name_int(0, "puntaje", Jugador[playerid][pPuntaje]);
    cache_get_value_name_int(0, "muertes", Jugador[playerid][pMuertes]);
    cache_get_value_name_int(0, "asesinatos", Jugador[playerid][pAsesinatos]);
    cache_get_value_name_int(0, "trabajo", Jugador[playerid][pTrabajo]);
    cache_get_value_name_int(0, "trabajo_nivel", Jugador[playerid][pTrabajoNivel]);
    cache_get_value_name_int(0, "trabajo_exp", Jugador[playerid][pTrabajoExp]);
    cache_get_value_name_int(0, "trabajo_ganado", Jugador[playerid][pTrabajoGanado]);
    cache_get_value_name_int(0, "skin", Jugador[playerid][pSkin]);
    cache_get_value_name_int(0, "licencia", Jugador[playerid][pLicencia]);
    cache_get_value_name_int(0, "interior", Jugador[playerid][pInterior]);
    cache_get_value_name_int(0, "mundo", Jugador[playerid][pMundo]);
    cache_get_value_name_int(0, "color", Jugador[playerid][pColor]);
    cache_get_value_name_int(0, "tiempo", Jugador[playerid][pTiempo]);
    cache_get_value_name_float(0, "pos_x", Jugador[playerid][pX]);
    cache_get_value_name_float(0, "pos_y", Jugador[playerid][pY]);
    cache_get_value_name_float(0, "pos_z", Jugador[playerid][pZ]);
    cache_get_value_name_float(0, "angulo", Jugador[playerid][pAngulo]);
    cache_get_value_name_float(0, "salud", Jugador[playerid][pSalud]);
    cache_get_value_name_float(0, "chaleco", Jugador[playerid][pChaleco]);
    cache_get_value_name(0, "armas", Jugador[playerid][pArmas], LONG_ARMA);

    if(Jugador[playerid][pColor] == -1 || Jugador[playerid][pColor] == 0)
    {
        Jugador[playerid][pColor] = ColorAleatorio();
    }

    if(Jugador[playerid][pTrabajoNivel] < 1) Jugador[playerid][pTrabajoNivel] = 1;
    if(Jugador[playerid][pTrabajo] < TRABAJO_NINGUNO || Jugador[playerid][pTrabajo] >= MAX_TRABAJOS)
    {
        Jugador[playerid][pTrabajo] = TRABAJO_NINGUNO;
    }

    IniciarSesion(playerid);
    return 1;
}

public CB_ExisteCuenta(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(Jugador[playerid][pLogueado]) return 1;

    new filas;
    cache_get_row_count(filas);

    if(filas > 0)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Ese usuario ya esta registrado. Inicia sesion.");
        MostrarDialogoMenu(playerid);
        return 1;
    }

    GenerarSalt(Jugador[playerid][pSalt], 16);
    HashClave(Jugador[playerid][pClaveTemp], Jugador[playerid][pSalt], Jugador[playerid][pHash]);

    new ip[24], fecha[32], query[768];
    GetPlayerIp(playerid, ip, sizeof(ip));
    FechaHoraActual(fecha, sizeof(fecha));

    Jugador[playerid][pSkin] = gSkinsCiudadano[random(sizeof(gSkinsCiudadano))];
    Jugador[playerid][pX] = DEPO_TAXI_X;
    Jugador[playerid][pY] = DEPO_TAXI_Y;
    Jugador[playerid][pZ] = DEPO_TAXI_Z;
    Jugador[playerid][pAngulo] = DEPO_TAXI_A;
    Jugador[playerid][pDinero] = DINERO_INICIAL;
    Jugador[playerid][pBanco] = BANCO_INICIAL;
    Jugador[playerid][pColor] = ColorAleatorio();

    mysql_format(DB, query, sizeof(query),
        "INSERT INTO `jugadores` (`usuario`,`password`,`salt`,`registro_ip`,`ultimo_ingreso`,`skin`,`color`,`dinero`,`banco`,`pos_x`,`pos_y`,`pos_z`,`angulo`) VALUES ('%e','%s','%s','%e','%s',%d,%d,%d,%d,%f,%f,%f,%f)",
        Jugador[playerid][pCuenta], Jugador[playerid][pHash], Jugador[playerid][pSalt], ip, fecha,
        Jugador[playerid][pSkin], Jugador[playerid][pColor], Jugador[playerid][pDinero],
        Jugador[playerid][pBanco], Jugador[playerid][pX], Jugador[playerid][pY],
        Jugador[playerid][pZ], Jugador[playerid][pAngulo]);

    mysql_tquery(DB, query, "CB_CrearCuenta", "ii", playerid, token);
    return 1;
}

public CB_CrearCuenta(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(Jugador[playerid][pLogueado]) return 1;

    Jugador[playerid][pID] = cache_insert_id();

    if(Jugador[playerid][pID] <= 0)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] No se pudo crear la cuenta. Intentalo de nuevo.");
        MostrarDialogoMenu(playerid);
        return 1;
    }

    new mensaje[128];
    format(mensaje, sizeof(mensaje), "[XatuRP] Cuenta %s creada con exito. Bienvenido a %s.",
        Jugador[playerid][pCuenta], NOMBRE_SERVIDOR);
    SendClientMessage(playerid, C_OK, mensaje);

    RegistrarAdmin(Jugador[playerid][pCuenta], "REGISTRO", "cuenta nueva creada");

    IniciarSesion(playerid);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Entrada al juego
 * ------------------------------------------------------------------------ */

IniciarSesion(playerid)
{
    Jugador[playerid][pLogueado] = true;
    Jugador[playerid][pEstado] = ESTADO_NINGUNO;
    Jugador[playerid][pUltimoSueldo] = gTick;
    gJugadoresLogueados++;

    OcultarUIInicio(playerid);
    TextDrawShowForPlayer(playerid, tdServidor);

    SetPlayerColor(playerid, Jugador[playerid][pColor]);
    SetPlayerScore(playerid, Jugador[playerid][pPuntaje]);

    AplicarSkin(playerid);
    SpawnPlayer(playerid);

    SincronizarDinero(playerid);
    DarArmasGuardadas(playerid);
    CargarVehiculosJugador(playerid);

    if(Jugador[playerid][pTrabajo] != TRABAJO_NINGUNO)
    {
        new msjTrabajo[128];
        format(msjTrabajo, sizeof(msjTrabajo), "[XatuRP] Tu trabajo es %s (nivel %d). Escribe /trabajos para continuar.",
            Trabajo[Jugador[playerid][pTrabajo]][trNombre], Jugador[playerid][pTrabajoNivel]);
        SendClientMessage(playerid, C_TRABAJO, msjTrabajo);
    }

    if(Jugador[playerid][pAdmin] > 0)
    {
        new msjAdmin[128];
        NivelAdminNombre(Jugador[playerid][pAdmin], msjAdmin, sizeof(msjAdmin));
        SendClientMessage(playerid, C_ADMIN, msjAdmin);
    }

    new mensaje[144];
    format(mensaje, sizeof(mensaje), "[XatuRP] %s entro al servidor (ID %d).", Jugador[playerid][pCuenta], playerid);
    SendClientMessageToAll(C_AVISO, mensaje);

    SetTimerEx("TimerMensajeBienvenida", 1200, false, "ii", playerid, Jugador[playerid][pToken]);
    return 1;
}

AplicarSkin(playerid)
{
    new skin = Jugador[playerid][pSkin];
    if(skin < 0 || skin > 311) skin = 298;

    SetSpawnInfo(playerid, 0, skin,
        Jugador[playerid][pX], Jugador[playerid][pY], Jugador[playerid][pZ], Jugador[playerid][pAngulo],
        0, 0, 0, 0, 0, 0);
    return 1;
}

SincronizarDinero(playerid)
{
    ResetPlayerMoney(playerid);
    if(Jugador[playerid][pDinero] > 0) GivePlayerMoney(playerid, Jugador[playerid][pDinero]);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Muerte y hospital
 * ------------------------------------------------------------------------ */

public OnPlayerDeath(playerid, killerid, reason)
{
    if(!Jugador[playerid][pLogueado]) return 1;

    Jugador[playerid][pMuertes]++;
    Jugador[playerid][pEsperandoMuerte] = true;

    if(killerid != INVALID_PLAYER_ID && killerid != playerid && IsPlayerConnected(killerid))
    {
        Jugador[killerid][pAsesinatos]++;
        Jugador[killerid][pPuntaje]++;
        SetPlayerScore(killerid, Jugador[killerid][pPuntaje]);

        new mensaje[144];
        format(mensaje, sizeof(mensaje), "[XatuRP] Fuiste asesinado por %s (ID %d).",
            Jugador[killerid][pNombre], killerid);
        SendClientMessage(playerid, C_ERROR, mensaje);
        format(mensaje, sizeof(mensaje), "[XatuRP] Mataste a %s (ID %d).", Jugador[playerid][pNombre], playerid);
        SendClientMessage(killerid, C_AVISO, mensaje);
    }
    else
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Has muerto. Seras atendido en el hospital.");
    }

    if(Jugador[playerid][pTrabajando]) TerminarTrabajo(playerid, false);

    SetTimerEx("TimerRevivir", TIEMPO_RESPAWN * 1000, false, "ii", playerid, Jugador[playerid][pToken]);

    #pragma unused reason
    return 1;
}

public TimerRevivir(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(!Jugador[playerid][pLogueado]) return 1;
    if(!Jugador[playerid][pEsperandoMuerte]) return 1;

    Jugador[playerid][pEsperandoMuerte] = false;
    Jugador[playerid][pSalud] = 100.0;
    Jugador[playerid][pChaleco] = 0.0;
    Jugador[playerid][pInterior] = 0;
    Jugador[playerid][pMundo] = 0;
    Jugador[playerid][pX] = HOSPITAL_X;
    Jugador[playerid][pY] = HOSPITAL_Y;
    Jugador[playerid][pZ] = HOSPITAL_Z;
    Jugador[playerid][pAngulo] = HOSPITAL_A;

    AplicarSkin(playerid);
    SpawnPlayer(playerid);
    DisablePlayerCheckpoint(playerid);

    new mensaje[160], monto[32];

    if(Jugador[playerid][pDinero] >= COSTO_HOSPITAL)
    {
        QuitarDinero(playerid, COSTO_HOSPITAL);
        FormatearDinero(COSTO_HOSPITAL, monto, sizeof(monto));
        format(mensaje, sizeof(mensaje), "[Hospital] Gastos medicos: %s", monto);
    }
    else if(Jugador[playerid][pBanco] >= COSTO_HOSPITAL)
    {
        Jugador[playerid][pBanco] -= COSTO_HOSPITAL;
        FormatearDinero(COSTO_HOSPITAL, monto, sizeof(monto));
        format(mensaje, sizeof(mensaje), "[Hospital] Gastos medicos debitados del banco: %s", monto);
    }
    else
    {
        Jugador[playerid][pBanco] = 0;
        Jugador[playerid][pDinero] = 0;
        SincronizarDinero(playerid);
        format(mensaje, sizeof(mensaje), "[Hospital] No pudiste pagar los gastos medicos. Quedaste en bancarrota.");
    }

    SendClientMessage(playerid, C_INFO, mensaje);
    GameTextForPlayer(playerid, "~b~Hospital General", 4000, 3);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Guardado de datos
 * ------------------------------------------------------------------------ */

GuardarJugador(playerid, bool:silencioso)
{
    if(!gDBActiva) return 0;
    if(!Jugador[playerid][pLogueado]) return 0;
    if(Jugador[playerid][pID] <= 0) return 0;

    if(IsPlayerConnected(playerid))
    {
        new Float:x, Float:y, Float:z, Float:ang;
        GetPlayerPos(playerid, x, y, z);
        GetPlayerFacingAngle(playerid, ang);

        Jugador[playerid][pX] = x;
        Jugador[playerid][pY] = y;
        Jugador[playerid][pZ] = z;
        Jugador[playerid][pAngulo] = ang;
        Jugador[playerid][pInterior] = GetPlayerInterior(playerid);
        Jugador[playerid][pMundo] = GetPlayerVirtualWorld(playerid);
        Jugador[playerid][pSkin] = GetPlayerSkin(playerid);
        Jugador[playerid][pDinero] = GetPlayerMoney(playerid);
        GetPlayerHealth(playerid, Jugador[playerid][pSalud]);
        GetPlayerArmour(playerid, Jugador[playerid][pChaleco]);
        GuardarArmas(playerid);
    }

    new fecha[32];
    FechaHoraActual(fecha, sizeof(fecha));

    new query[1600];
    mysql_format(DB, query, sizeof(query),
        "UPDATE `jugadores` SET `dinero`=%d,`banco`=%d,`puntaje`=%d,`muertes`=%d,`asesinatos`=%d,`trabajo`=%d,`trabajo_nivel`=%d,`trabajo_exp`=%d,`trabajo_ganado`=%d,`skin`=%d,`licencia`=%d,`interior`=%d,`mundo`=%d,`pos_x`=%f,`pos_y`=%f,`pos_z`=%f,`angulo`=%f,`salud`=%f,`chaleco`=%f,`color`=%d,`tiempo`=%d,`armas`='%e',`ultimo_ingreso`='%s' WHERE `id`=%d",
        Jugador[playerid][pDinero], Jugador[playerid][pBanco], Jugador[playerid][pPuntaje],
        Jugador[playerid][pMuertes], Jugador[playerid][pAsesinatos], Jugador[playerid][pTrabajo],
        Jugador[playerid][pTrabajoNivel], Jugador[playerid][pTrabajoExp], Jugador[playerid][pTrabajoGanado],
        Jugador[playerid][pSkin], Jugador[playerid][pLicencia], Jugador[playerid][pInterior],
        Jugador[playerid][pMundo], Jugador[playerid][pX], Jugador[playerid][pY], Jugador[playerid][pZ],
        Jugador[playerid][pAngulo], Jugador[playerid][pSalud], Jugador[playerid][pChaleco],
        Jugador[playerid][pColor], Jugador[playerid][pTiempo], Jugador[playerid][pArmas],
        fecha, Jugador[playerid][pID]);

    mysql_pquery(DB, query, "", "");

    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vTipo] == VEH_PROPIO &&
           strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) == 0)
        {
            GuardarVehiculo(i);
        }
    }

    if(!silencioso) SendClientMessage(playerid, C_OK, "[XatuRP] Tus datos fueron guardados.");
    return 1;
}

GuardarArmas(playerid)
{
    new texto[LONG_ARMA], pieza[24], arma, balas;
    texto[0] = EOS;

    for(new slot = 0; slot < 13; slot++)
    {
        GetPlayerWeaponData(playerid, slot, arma, balas);
        if(arma > 0 && balas > 0)
        {
            format(pieza, sizeof(pieza), "%d,%d;", arma, balas);
            strcat(texto, pieza, sizeof(texto));
        }
    }

    format(Jugador[playerid][pArmas], LONG_ARMA, "%s", texto);
    return 1;
}

DarArmasGuardadas(playerid)
{
    ResetPlayerWeapons(playerid);

    new texto[LONG_ARMA];
    format(texto, sizeof(texto), "%s", Jugador[playerid][pArmas]);

    new indice = 0;
    while(texto[indice] != EOS)
    {
        new arma = LeerNumero(texto, indice);
        new balas = LeerNumero(texto, indice);

        if(arma > 0 && balas > 0) GivePlayerWeapon(playerid, arma, balas);
    }
    return 1;
}

LeerNumero(const texto[], &indice)
{
    new valor = 0;
    new digitos = 0;

    while(texto[indice] >= '0' && texto[indice] <= '9')
    {
        valor = valor * 10 + (texto[indice] - '0');
        indice++;
        digitos++;
    }

    if(digitos == 0 && texto[indice] != EOS) indice++;

    if(texto[indice] == ',' || texto[indice] == ';') indice++;

    return valor;
}

/* --------------------------------------------------------------------------
 *  Estado inicial del jugador
 * ------------------------------------------------------------------------ */

ResetearJugador(playerid)
{
    Jugador[playerid][pNombre][0]      = EOS;
    Jugador[playerid][pCuenta][0]      = EOS;
    Jugador[playerid][pClaveTemp][0]   = EOS;
    Jugador[playerid][pHash][0]        = EOS;
    Jugador[playerid][pSalt][0]        = EOS;
    Jugador[playerid][pArmas][0]       = EOS;

    Jugador[playerid][pID]             = 0;
    Jugador[playerid][pEstado]         = ESTADO_NINGUNO;
    Jugador[playerid][pIntentos]       = 0;
    Jugador[playerid][pLogueado]       = false;
    Jugador[playerid][pAdmin]          = 0;
    Jugador[playerid][pDinero]         = 0;
    Jugador[playerid][pBanco]          = 0;
    Jugador[playerid][pPuntaje]        = 0;
    Jugador[playerid][pMuertes]        = 0;
    Jugador[playerid][pAsesinatos]     = 0;
    Jugador[playerid][pTrabajo]        = TRABAJO_NINGUNO;
    Jugador[playerid][pTrabajoNivel]   = 1;
    Jugador[playerid][pTrabajoExp]     = 0;
    Jugador[playerid][pTrabajoGanado]  = 0;
    Jugador[playerid][pSkin]           = 298;
    Jugador[playerid][pLicencia]       = 0;
    Jugador[playerid][pInterior]       = 0;
    Jugador[playerid][pMundo]          = 0;
    Jugador[playerid][pX]              = DEPO_TAXI_X;
    Jugador[playerid][pY]              = DEPO_TAXI_Y;
    Jugador[playerid][pZ]              = DEPO_TAXI_Z;
    Jugador[playerid][pAngulo]         = DEPO_TAXI_A;
    Jugador[playerid][pSalud]          = 100.0;
    Jugador[playerid][pChaleco]        = 0.0;
    Jugador[playerid][pColor]          = 0xB4B5B7FF;
    Jugador[playerid][pTiempo]         = 0;

    Jugador[playerid][pUltimoCmd]      = 0;
    Jugador[playerid][pComandos]       = 0;
    Jugador[playerid][pUltimoTexto]    = 0;
    Jugador[playerid][pMuteHasta]      = 0;
    Jugador[playerid][pFreezeHasta]    = 0;
    Jugador[playerid][pMuertoHasta]    = 0;
    Jugador[playerid][pEsperandoMuerte] = false;
    Jugador[playerid][pVehTrabajo]     = 0;
    Jugador[playerid][pVehPrueba]      = 0;
    Jugador[playerid][pPruebaHasta]    = 0;
    Jugador[playerid][pFase]           = RUTA_PUNTO_A;
    Jugador[playerid][pPunto]          = 0;
    Jugador[playerid][pCarga]          = 0;
    Jugador[playerid][pGanancia]       = 0;
    Jugador[playerid][pTrabajando]     = false;
    Jugador[playerid][pTiempoConexion] = 0;
    Jugador[playerid][pUltimoSueldo]   = 0;
    Jugador[playerid][pAdminSeleccionado] = INVALID_PLAYER_ID;
    Jugador[playerid][pVehSeleccionado] = 0;
    Jugador[playerid][pCatalogoSeleccionado] = 0;
    Jugador[playerid][pTrabajoSeleccionado] = 0;
    Jugador[playerid][pConcesionario]  = 0;
    Jugador[playerid][pAccionBanco]    = 0;

    Reporte[playerid][rpActiva]        = 0;
    gUltimoAvisoAsistencia[playerid]   = 0;
    return 1;
}

/* ==========================================================================
 *  04. CHAT ROLEPLAY Y COMANDOS DE JUGADOR
 * ========================================================================== */

public OnPlayerText(playerid, text[])
{
    if(!Jugador[playerid][pLogueado]) return 0;

    if(Jugador[playerid][pMuteHasta] > gTick)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Estas silenciado, no puedes hablar.");
        return 0;
    }

    if(strlen(text) == 0) return 0;

    new ahora = GetTickCount();
    if(ahora - Jugador[playerid][pUltimoTexto] < 500) return 0;
    Jugador[playerid][pUltimoTexto] = ahora;

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new mensaje[220];
    format(mensaje, sizeof(mensaje), "%s dice: %s", Jugador[playerid][pNombre], text);
    EnviarCercanos(playerid, mensaje, C_CHAT, 20.0, px, py, pz);

    #pragma unused text
    return 0;
}

EnviarCercanos(playerid, const mensaje[], color, Float:rango, Float:px, Float:py, Float:pz)
{
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;
        if(GetPlayerInterior(i) != GetPlayerInterior(playerid)) continue;
        if(GetPlayerVirtualWorld(i) != GetPlayerVirtualWorld(playerid)) continue;
        if(IsPlayerInRangeOfPoint(i, rango, px, py, pz)) SendClientMessage(i, color, mensaje);
    }
    return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    /* ---------- acceso restringido ---------- */
    if(!Jugador[playerid][pLogueado])
    {
        if(!strcmp(cmdtext, "/salir", true)) { Kick(playerid); return 1; }
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Debes iniciar sesion para usar comandos.");
        return 1;
    }

    new cmd[32], idx, params[160];
    cmd = ExtraerComando(cmdtext, idx);
    RestoComando(cmdtext, idx, params, sizeof(params));

    /* ---------- anti flood ---------- */
    new ahora = GetTickCount();
    if(ahora - Jugador[playerid][pUltimoCmd] > 3000) Jugador[playerid][pComandos] = 0;
    Jugador[playerid][pUltimoCmd] = ahora;
    Jugador[playerid][pComandos]++;

    if(Jugador[playerid][pComandos] > 15)
    {
        SendClientMessage(playerid, C_ERROR, "[XatuRP] Desconectado por enviar comandos demasiado rapido.");
        Kick(playerid);
        return 1;
    }

    new mensaje[256], pidx;

    /* ==================================================================== */
    /*  COMANDOS BASICOS                                                    */
    /* ==================================================================== */

    if(!strcmp(cmd, "/ayuda", true) || !strcmp(cmd, "/comandos", true))
    {
        MostrarAyuda(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/salir", true))
    {
        GuardarJugador(playerid, true);
        SendClientMessage(playerid, C_INFO, "[XatuRP] Datos guardados. Hasta pronto.");
        Kick(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/id", true))
    {
        format(mensaje, sizeof(mensaje), "[XatuRP] Tu ID es %d y tu cuenta es %s (registro #%d).",
            playerid, Jugador[playerid][pCuenta], Jugador[playerid][pID]);
        SendClientMessage(playerid, C_INFO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/hora", true))
    {
        new h, m, s, dia, mes, anio;
        gettime(h, m, s);
        getdate(anio, mes, dia);
        format(mensaje, sizeof(mensaje), "[XatuRP] Fecha %02d/%02d/%d - Hora %02d:%02d", dia, mes, anio, h, m);
        SendClientMessage(playerid, C_INFO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/tiempo", true))
    {
        new sesion[32], total[32];
        TiempoTexto(Jugador[playerid][pTiempoConexion], sesion, sizeof(sesion));
        TiempoTexto(Jugador[playerid][pTiempo], total, sizeof(total));
        format(mensaje, sizeof(mensaje), "[XatuRP] Tiempo de esta sesion: %s | Total de la cuenta: %s", sesion, total);
        SendClientMessage(playerid, C_INFO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/stats", true) || !strcmp(cmd, "/estadisticas", true))
    {
        new dinero[32], banco[32], trabajo[64];

        FormatearDinero(Jugador[playerid][pDinero], dinero, sizeof(dinero));
        FormatearDinero(Jugador[playerid][pBanco], banco, sizeof(banco));

        if(Jugador[playerid][pTrabajo] == TRABAJO_NINGUNO)
            format(trabajo, sizeof(trabajo), "Desempleado");
        else
            format(trabajo, sizeof(trabajo), "%s (nivel %d)",
                Trabajo[Jugador[playerid][pTrabajo]][trNombre], Jugador[playerid][pTrabajoNivel]);

        SendClientMessage(playerid, C_INFO, "[XatuRP] ============ ESTADISTICAS ============");
        format(mensaje, sizeof(mensaje), "Cuenta: %s (ID %d)  Admin: %d", Jugador[playerid][pCuenta], Jugador[playerid][pID], Jugador[playerid][pAdmin]);
        SendClientMessage(playerid, C_INFO, mensaje);
        format(mensaje, sizeof(mensaje), "Efectivo: %s  Banco: %s  Puntaje: %d", dinero, banco, Jugador[playerid][pPuntaje]);
        SendClientMessage(playerid, C_INFO, mensaje);
        format(mensaje, sizeof(mensaje), "Muertes: %d  Asesinatos: %d  Licencia: %s",
            Jugador[playerid][pMuertes], Jugador[playerid][pAsesinatos],
            Jugador[playerid][pLicencia] ? "Si" : "No");
        SendClientMessage(playerid, C_INFO, mensaje);
        format(mensaje, sizeof(mensaje), "Trabajo: %s  Experiencia: %d  Ganado: %d",
            trabajo, Jugador[playerid][pTrabajoExp], Jugador[playerid][pTrabajoGanado]);
        SendClientMessage(playerid, C_INFO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/admines", true))
    {
        new lista[512], nivel[32], encontrados = 0;

        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;
            if(Jugador[i][pAdmin] <= 0) continue;
            NivelAdminNombre(Jugador[i][pAdmin], nivel, sizeof(nivel));
            format(mensaje, sizeof(mensaje), "%s - %s (ID %d)\n", Jugador[i][pNombre], nivel, i);
            strcat(lista, mensaje, sizeof(lista));
            encontrados++;
        }

        if(encontrados == 0)
        {
            SendClientMessage(playerid, C_INFO, "[XatuRP] No hay administradores conectados.");
        }
        else
        {
            new tituloEquipo[64];
            format(tituloEquipo, sizeof(tituloEquipo), "{FFCC00}Equipo de %s", NOMBRE_SERVIDOR);
            ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX, tituloEquipo, lista, "Cerrar", "");
        }
        return 1;
    }

    if(!strcmp(cmd, "/jugadores", true))
    {
        new lista[1024];
        JugadoresOnline(lista, sizeof(lista));
        ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX,
            "{FFCC00}Jugadores conectados", lista, "Cerrar", "");
        return 1;
    }

    if(!strcmp(cmd, "/reportar", true))
    {
        pidx = 0;
        new idTexto[24], motivo[96];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        RestoComando(params, pidx, motivo, sizeof(motivo));

        new id = strval(idTexto);

        if(strlen(idTexto) == 0 || strlen(motivo) < 3)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /reportar [id] [motivo]");
            return 1;
        }

        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Ese jugador no esta conectado.");
            return 1;
        }

        new hueco = -1;
        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(Reporte[i][rpActiva] == 0) { hueco = i; break; }
        }

        if(hueco == -1)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] La cola de reportes esta llena, espera un momento.");
            return 1;
        }

        Reporte[hueco][rpActiva] = 1;
        Reporte[hueco][rpDe] = playerid;
        format(Reporte[hueco][rpDeNombre], LONG_USUARIO, "%s", Jugador[playerid][pNombre]);
        Reporte[hueco][rpContra] = id;
        format(Reporte[hueco][rpContraNombre], LONG_USUARIO, "%s", Jugador[id][pNombre]);
        format(Reporte[hueco][rpRazon], MAX_REPORTE_LEN, "%s", motivo);

        format(mensaje, sizeof(mensaje), "[Reporte] %s reporto a %s: %s",
            Jugador[playerid][pNombre], Jugador[id][pNombre], motivo);
        EnviarAdmin(mensaje, C_ADMIN);

        format(mensaje, sizeof(mensaje), "[XatuRP] Reporte enviado contra %s. Un administrador lo revisara.", Jugador[id][pNombre]);
        SendClientMessage(playerid, C_OK, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/reportes", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE))
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Comando exclusivo del staff.");
            return 1;
        }
        MostrarDialogoReportes(playerid);
        return 1;
    }

    /* ==================================================================== */
    /*  CHAT ROLEPLAY                                                       */
    /* ==================================================================== */

    if(!strcmp(cmd, "/me", true))
    {
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /me [accion]");
            return 1;
        }
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        format(mensaje, sizeof(mensaje), "* %s %s", Jugador[playerid][pNombre], params);
        EnviarCercanos(playerid, mensaje, C_RP, 20.0, px, py, pz);
        return 1;
    }

    if(!strcmp(cmd, "/do", true))
    {
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /do [descripcion]");
            return 1;
        }
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        format(mensaje, sizeof(mensaje), "* %s (( %s ))", params, Jugador[playerid][pNombre]);
        EnviarCercanos(playerid, mensaje, C_RP, 20.0, px, py, pz);
        return 1;
    }

    if(!strcmp(cmd, "/b", true))
    {
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /b [mensaje fuera de rol]");
            return 1;
        }
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        format(mensaje, sizeof(mensaje), "%s (ID %d): (( %s ))", Jugador[playerid][pNombre], playerid, params);
        EnviarCercanos(playerid, mensaje, C_OOC, 20.0, px, py, pz);
        return 1;
    }

    if(!strcmp(cmd, "/s", true) || !strcmp(cmd, "/gritar", true))
    {
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /s [mensaje]");
            return 1;
        }
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        format(mensaje, sizeof(mensaje), "%s grita: %s !", Jugador[playerid][pNombre], params);
        EnviarCercanos(playerid, mensaje, C_CHAT, 35.0, px, py, pz);
        return 1;
    }

    /* ==================================================================== */
    /*  DINERO Y BANCO                                                      */
    /* ==================================================================== */

    if(!strcmp(cmd, "/dinero", true) || !strcmp(cmd, "/efectivo", true))
    {
        new dinero[32], banco[32];
        FormatearDinero(Jugador[playerid][pDinero], dinero, sizeof(dinero));
        FormatearDinero(Jugador[playerid][pBanco], banco, sizeof(banco));
        format(mensaje, sizeof(mensaje), "[XatuRP] Efectivo: %s | Banco: %s", dinero, banco);
        SendClientMessage(playerid, C_DINERO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/banco", true))
    {
        MostrarDialogoBanco(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/depositar", true))
    {
        new monto = strval(params);
        if(monto <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /depositar [cantidad]");
            return 1;
        }
        if(monto > Jugador[playerid][pDinero])
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] No tienes tanto efectivo.");
            return 1;
        }

        QuitarDinero(playerid, monto);
        Jugador[playerid][pBanco] += monto;

        new texto[32], texto2[32];
        FormatearDinero(monto, texto, sizeof(texto));
        FormatearDinero(Jugador[playerid][pBanco], texto2, sizeof(texto2));
        format(mensaje, sizeof(mensaje), "[Banco] Depositaste %s. Saldo: %s", texto, texto2);
        SendClientMessage(playerid, C_DINERO, mensaje);
        GuardarJugador(playerid, true);
        return 1;
    }

    if(!strcmp(cmd, "/retirar", true))
    {
        new monto = strval(params);
        if(monto <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /retirar [cantidad]");
            return 1;
        }
        if(monto > Jugador[playerid][pBanco])
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] No tienes tanto dinero en el banco.");
            return 1;
        }

        Jugador[playerid][pBanco] -= monto;
        DarDinero(playerid, monto);

        new texto[32], texto2[32];
        FormatearDinero(monto, texto, sizeof(texto));
        FormatearDinero(Jugador[playerid][pBanco], texto2, sizeof(texto2));
        format(mensaje, sizeof(mensaje), "[Banco] Retiraste %s. Saldo: %s", texto, texto2);
        SendClientMessage(playerid, C_DINERO, mensaje);
        GuardarJugador(playerid, true);
        return 1;
    }

    if(!strcmp(cmd, "/pagar", true) || !strcmp(cmd, "/dar", true))
    {
        pidx = 0;
        new idTexto[24], montoTexto[24];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, montoTexto, sizeof(montoTexto));

        new id = strval(idTexto);
        new monto = strval(montoTexto);

        if(strlen(idTexto) == 0 || monto <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Uso: /pagar [id] [cantidad]");
            return 1;
        }
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] Ese jugador no esta conectado.");
            return 1;
        }
        if(monto > Jugador[playerid][pDinero])
        {
            SendClientMessage(playerid, C_ERROR, "[XatuRP] No tienes tanto efectivo.");
            return 1;
        }

        QuitarDinero(playerid, monto);
        DarDinero(id, monto);

        new texto[32];
        FormatearDinero(monto, texto, sizeof(texto));
        format(mensaje, sizeof(mensaje), "[XatuRP] Le pagaste %s a %s.", texto, Jugador[id][pNombre]);
        SendClientMessage(playerid, C_DINERO, mensaje);
        format(mensaje, sizeof(mensaje), "[XatuRP] %s te pago %s.", Jugador[playerid][pNombre], texto);
        SendClientMessage(id, C_DINERO, mensaje);
        return 1;
    }

    /* ==================================================================== */
    /*  LICENCIA DE CONDUCIR                                                */
    /* ==================================================================== */

    if(!strcmp(cmd, "/licencia", true))
    {
        if(Jugador[playerid][pLicencia])
            SendClientMessage(playerid, C_OK, "[Licencia] Tienes licencia de conducir vigente.");
        else
            SendClientMessage(playerid, C_AVISO, "[Licencia] No tienes licencia. Comprala en el Registro de Licencias con /comprarlicencia.");
        return 1;
    }

    if(!strcmp(cmd, "/comprarlicencia", true))
    {
        if(Jugador[playerid][pLicencia])
        {
            SendClientMessage(playerid, C_AVISO, "[Licencia] Ya tienes licencia de conducir.");
            return 1;
        }
        if(!IsPlayerInRangeOfPoint(playerid, 15.0, LICENCIAS_X, LICENCIAS_Y, LICENCIAS_Z))
        {
            SendClientMessage(playerid, C_ERROR, "[Licencia] Debes estar en el Registro de Licencias (marcador azul del mapa de la ciudad).");
            return 1;
        }
        if(Jugador[playerid][pDinero] < PRECIO_LICENCIA)
        {
            SendClientMessage(playerid, C_ERROR, "[Licencia] La licencia cuesta $5.000 y no tienes suficiente efectivo.");
            return 1;
        }

        QuitarDinero(playerid, PRECIO_LICENCIA);
        Jugador[playerid][pLicencia] = 1;
        SendClientMessage(playerid, C_OK, "[Licencia] Felicidades, ya puedes comprar vehiculos en el concesionario.");
        GameTextForPlayer(playerid, "~g~Licencia obtenida", 4000, 3);
        return 1;
    }

    /* ==================================================================== */
    /*  TRABAJOS                                                            */
    /* ==================================================================== */

    if(!strcmp(cmd, "/trabajos", true) || !strcmp(cmd, "/trabajo", true))
    {
        MostrarDialogoTrabajos(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/dejartrabajo", true) || !strcmp(cmd, "/renunciar", true))
    {
        if(Jugador[playerid][pTrabajo] == TRABAJO_NINGUNO)
        {
            SendClientMessage(playerid, C_ERROR, "[Trabajo] No tienes trabajo.");
            return 1;
        }
        format(mensaje, sizeof(mensaje), "[Trabajo] Renunciaste a tu empleo de %s.", Trabajo[Jugador[playerid][pTrabajo]][trNombre]);
        SendClientMessage(playerid, C_TRABAJO, mensaje);
        Jugador[playerid][pTrabajo] = TRABAJO_NINGUNO;
        Jugador[playerid][pTrabajoNivel] = 1;
        TerminarTrabajo(playerid, false);
        return 1;
    }

    if(!strcmp(cmd, "/carga", true) || !strcmp(cmd, "/mitrabajo", true))
    {
        DetallesTrabajo(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/asistencia", true))
    {
        NuevaAsistencia(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/asistencias", true))
    {
        MostrarAsistencias(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/reparar", true))
    {
        RepararAsistencia(playerid);
        return 1;
    }

    /* ==================================================================== */
    /*  CONCESIONARIO                                                       */
    /* ==================================================================== */

    if(!strcmp(cmd, "/comprar", true) || !strcmp(cmd, "/catalogo", true))
    {
        new indice = -1;
        if(!EsConcesionarioCercano(playerid, indice))
        {
            SendClientMessage(playerid, C_ERROR, "[Concesionario] Debes estar en un concesionario para ver el catalogo.");
            return 1;
        }
        MostrarCatalogo(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/probar", true))
    {
        new indice = -1;
        if(!EsConcesionarioCercano(playerid, indice))
        {
            SendClientMessage(playerid, C_ERROR, "[Concesionario] Debes estar en un concesionario para probar un vehiculo.");
            return 1;
        }
        if(Jugador[playerid][pVehPrueba] != 0)
        {
            SendClientMessage(playerid, C_AVISO, "[Concesionario] Ya tienes un vehiculo de prueba. Usa /devolver.");
            return 1;
        }

        new item = (strlen(params) == 0) ? -1 : strval(params);
        if(item < 0 || item >= MAX_CATALOGO)
        {
            new lista[1024], precio[32];
            for(new i = 0; i < MAX_CATALOGO; i++)
            {
                FormatearDinero(gCatPrecio[i], precio, sizeof(precio));
                format(mensaje, sizeof(mensaje), "%s - %s\n", gCatNombre[i], precio);
                strcat(lista, mensaje, sizeof(lista));
            }
            ShowPlayerDialog(playerid, DLG_PRUEBA, DIALOG_STYLE_LIST,
                "{FFCC00}Prueba de manejo", lista, "Elegir", "Cancelar");
            return 1;
        }

        ProbarVehiculo(playerid, item);
        return 1;
    }

    if(!strcmp(cmd, "/devolver", true))
    {
        DevolverVehiculoPrueba(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/concesionario", true) || !strcmp(cmd, "/concesionarios", true))
    {
        new lista[256];
        for(new i = 0; i < MAX_CONCESIONARIOS; i++)
        {
            format(mensaje, sizeof(mensaje), "%s - posicion %.0f, %.0f\n",
                Concesionario[i][cnNombre], Concesionario[i][cnX], Concesionario[i][cnY]);
            strcat(lista, mensaje, sizeof(lista));
        }
        strcat(lista, "\nUsa /comprar para ver el catalogo y /probar para manejar.", sizeof(lista));
        strcat(lista, "\nNecesitas licencia de conducir (/comprarlicencia).", sizeof(lista));
        ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX, "{FFCC00}Concesionarios", lista, "Cerrar", "");
        return 1;
    }

    /* ==================================================================== */
    /*  VEHICULOS PROPIOS                                                   */
    /* ==================================================================== */

    if(!strcmp(cmd, "/vehiculos", true) || !strcmp(cmd, "/autos", true) || !strcmp(cmd, "/misautos", true))
    {
        MostrarDialogoVehiculos(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/vender", true))
    {
        new numero = strval(params);
        if(numero <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Vehiculo] Uso: /vender [numero de la lista /vehiculos]");
            return 1;
        }

        new indice = -1, contador = 0;
        for(new i = 0; i < MAX_VEH_PROPIOS; i++)
        {
            if(Vehiculo[i][vTipo] != VEH_PROPIO) continue;
            if(strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) != 0) continue;
            contador++;
            if(contador == numero) { indice = i; break; }
        }

        if(indice == -1)
        {
            SendClientMessage(playerid, C_ERROR, "[Vehiculo] No tienes un vehiculo con ese numero.");
            return 1;
        }

        VenderVehiculo(playerid, indice);
        return 1;
    }

    if(!strcmp(cmd, "/estacionar", true) || !strcmp(cmd, "/parking", true))
    {
        EstacionarVehiculo(playerid);
        return 1;
    }

    if(!strcmp(cmd, "/motor", true))
    {
        ToggleParteVehiculo(playerid, 0);
        return 1;
    }
    if(!strcmp(cmd, "/luces", true))
    {
        ToggleParteVehiculo(playerid, 1);
        return 1;
    }
    if(!strcmp(cmd, "/capot", true))
    {
        ToggleParteVehiculo(playerid, 2);
        return 1;
    }
    if(!strcmp(cmd, "/puertas", true))
    {
        ToggleParteVehiculo(playerid, 3);
        return 1;
    }
    if(!strcmp(cmd, "/baul", true))
    {
        ToggleParteVehiculo(playerid, 4);
        return 1;
    }

    if(!strcmp(cmd, "/cerrar", true) || !strcmp(cmd, "/abrir", true))
    {
        new vehiculo = GetPlayerVehicleID(playerid);
        new indice = IndiceVehiculo(vehiculo);

        if(vehiculo == 0 || indice == -1)
        {
            SendClientMessage(playerid, C_ERROR, "[Vehiculo] Debes estar dentro de un vehiculo tuyo.");
            return 1;
        }
        if(Vehiculo[indice][vTipo] != VEH_PROPIO ||
           strcmp(Vehiculo[indice][vPropietario], Jugador[playerid][pCuenta], false) != 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Vehiculo] Ese vehiculo no es tuyo.");
            return 1;
        }

        new estado = !strcmp(cmd, "/cerrar", true);
        Vehiculo[indice][vCerrado] = estado;
        BloquearVehiculo(vehiculo, estado ? true : false);

        new Float:vx, Float:vy, Float:vz;
        GetVehiclePos(vehiculo, vx, vy, vz);
        PlayerPlaySound(playerid, 1145, vx, vy, vz);

        format(mensaje, sizeof(mensaje), "[Vehiculo] %s tu vehiculo (placa %s).",
            estado ? "Cerraste" : "Abriste", Vehiculo[indice][vPlaca]);
        SendClientMessage(playerid, C_INFO, mensaje);
        return 1;
    }

    /* ==================================================================== */
    /*  ADMINISTRACION                                                      */
    /* ==================================================================== */

    if(cmd[0] == '/')
    {
        if(ComandosAdmin(playerid, cmd, params)) return 1;
    }

    format(mensaje, sizeof(mensaje), "[XatuRP] El comando %s no existe. Usa /ayuda.", cmd);
    SendClientMessage(playerid, C_ERROR, mensaje);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Ayuda
 * ------------------------------------------------------------------------ */

MostrarAyuda(playerid)
{
    new lista[256];
    format(lista, sizeof(lista), "{FFFFFF}Informacion basica\nDinero y banco\nTrabajos\nConcesionario y vehiculos\nRol y comunicacion\nReportes y staff");

    new titulo[64];
    format(titulo, sizeof(titulo), "{FFCC00}%s {FFFFFF}- Ayuda", NOMBRE_SERVIDOR);
    ShowPlayerDialog(playerid, DLG_AYUDA, DIALOG_STYLE_LIST, titulo, lista, "Ver", "Cerrar");
    return 1;
}

/* --------------------------------------------------------------------------
 *  Sueldo periodico
 * ------------------------------------------------------------------------ */

ChequeDePago()
{
    new pagados = 0;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;

        new sueldo = PAGO_BASE;
        new extra = 0;

        if(Jugador[i][pTrabajo] != TRABAJO_NINGUNO)
            extra = Jugador[i][pTrabajoNivel] * 75;

        new interes = (Jugador[i][pBanco] * INTERES_BANCO) / 100;

        DarDinero(i, sueldo + extra);
        Jugador[i][pBanco] += interes;
        Jugador[i][pUltimoSueldo] = gTick;
        Jugador[i][pPuntaje] += 1;
        SetPlayerScore(i, Jugador[i][pPuntaje]);

        new mensaje[192], texto[32], texto2[32];
        FormatearDinero(sueldo + extra, texto, sizeof(texto));
        FormatearDinero(interes, texto2, sizeof(texto2));
        format(mensaje, sizeof(mensaje), "[Sueldo] Recibiste %s (%s de intereses del banco).", texto, texto2);
        SendClientMessage(i, C_DINERO, mensaje);

        pagados++;
    }

    if(pagados > 0) printf("[XatuRP] Cheque de pago entregado a %d jugador(es).", pagados);
    return 1;
}

DarDinero(playerid, cantidad)
{
    Jugador[playerid][pDinero] += cantidad;
    GivePlayerMoney(playerid, cantidad);
    return 1;
}

QuitarDinero(playerid, cantidad)
{
    Jugador[playerid][pDinero] -= cantidad;
    GivePlayerMoney(playerid, -cantidad);
    return 1;
}

/* ==========================================================================
 *  05. SISTEMA DE TRABAJOS (6 TRABAJOS)
 * ========================================================================== */

#define FASE_RECOGER    0
#define FASE_ENTREGAR   1
#define FASE_VENDER     2

CantidadPuntos(trabajo)
{
    switch(trabajo)
    {
        case TRABAJO_TAXISTA:    return sizeof(gPuntosTaxi);
        case TRABAJO_CAMIONERO:  return sizeof(gPuntosCamion);
        case TRABAJO_BASURERO:   return sizeof(gPuntosBasura);
        case TRABAJO_REPARTIDOR: return sizeof(gPuntosReparto);
        case TRABAJO_MINERO:     return sizeof(gPuntosMina);
    }
    return 0;
}

ObtenerPunto(trabajo, indice, &Float:x, &Float:y, &Float:z)
{
    switch(trabajo)
    {
        case TRABAJO_TAXISTA:
        {
            x = gPuntosTaxi[indice][0];
            y = gPuntosTaxi[indice][1];
            z = gPuntosTaxi[indice][2];
        }
        case TRABAJO_CAMIONERO:
        {
            x = gPuntosCamion[indice][0];
            y = gPuntosCamion[indice][1];
            z = gPuntosCamion[indice][2];
        }
        case TRABAJO_BASURERO:
        {
            x = gPuntosBasura[indice][0];
            y = gPuntosBasura[indice][1];
            z = gPuntosBasura[indice][2];
        }
        case TRABAJO_REPARTIDOR:
        {
            x = gPuntosReparto[indice][0];
            y = gPuntosReparto[indice][1];
            z = gPuntosReparto[indice][2];
        }
        case TRABAJO_MINERO:
        {
            x = gPuntosMina[indice][0];
            y = gPuntosMina[indice][1];
            z = gPuntosMina[indice][2];
        }
        default:
        {
            x = 0.0; y = 0.0; z = 0.0;
            return 0;
        }
    }
    return 1;
}

/* --------------------------------------------------------------------------
 *  Dialogos
 * ------------------------------------------------------------------------ */

MostrarDialogoTrabajos(playerid)
{
    new lista[1024], fila[192];

    for(new i = 0; i < MAX_TRABAJOS; i++)
    {
        format(fila, sizeof(fila), "{FFFFFF}%s{AAAAAA} - %s (pago base $%d)\n",
            Trabajo[i][trNombre], Trabajo[i][trDesc], Trabajo[i][trPago]);
        strcat(lista, fila, sizeof(lista));
    }

    strcat(lista, "\n{FFFFFF}Elegir un trabajo te lleva al deposito y te entrega el vehiculo.", sizeof(lista));

    new titulo[64];
    format(titulo, sizeof(titulo), "{FFCC00}Oficina de Empleo %s", NOMBRE_SERVIDOR);
    ShowPlayerDialog(playerid, DLG_TRABAJOS, DIALOG_STYLE_LIST, titulo, lista, "Elegir", "Cancelar");
    return 1;
}

/* --------------------------------------------------------------------------
 *  Empezar / terminar
 * ------------------------------------------------------------------------ */

DarTrabajo(playerid, trabajo)
{
    if(trabajo < 0 || trabajo >= MAX_TRABAJOS) return 0;

    if(Jugador[playerid][pTrabajando]) TerminarTrabajo(playerid, false);

    if(Jugador[playerid][pTrabajo] != trabajo)
    {
        Jugador[playerid][pTrabajo] = trabajo;
        Jugador[playerid][pTrabajoNivel] = 1;
        Jugador[playerid][pTrabajoExp] = 0;
    }

    Jugador[playerid][pTrabajando] = true;
    Jugador[playerid][pCarga] = 0;
    Jugador[playerid][pGanancia] = 0;
    Jugador[playerid][pFase] = FASE_RECOGER;
    Jugador[playerid][pPunto] = -1;

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    Jugador[playerid][pInterior] = 0;
    Jugador[playerid][pMundo] = 0;
    SetPlayerPos(playerid, Trabajo[trabajo][trX], Trabajo[trabajo][trY], Trabajo[trabajo][trZ]);
    SetPlayerFacingAngle(playerid, Trabajo[trabajo][trA]);
    SetPlayerHealth(playerid, 100.0);

    CrearVehiculoTrabajo(playerid);

    new mensaje[160];
    format(mensaje, sizeof(mensaje), "[Trabajo] Empezaste a trabajar como %s (nivel %d).",
        Trabajo[trabajo][trNombre], Jugador[playerid][pTrabajoNivel]);
    SendClientMessage(playerid, C_TRABAJO, mensaje);

    if(trabajo == TRABAJO_MECANICO)
    {
        SendClientMessage(playerid, C_TRABAJO, "[Trabajo] Espera pedidos: los jugadores usan /asistencia. Mira /asistencias y arregla con /reparar.");
    }
    else
    {
        SendClientMessage(playerid, C_TRABAJO, "[Trabajo] Sigue el marcador rojo. Usa /carga para ver tu progreso y /dejartrabajo para renunciar.");
    }

    SiguientePuntoTrabajo(playerid);
    MostrarEstadoTrabajo(playerid);
    return 1;
}

CrearVehiculoTrabajo(playerid)
{
    new trabajo = Jugador[playerid][pTrabajo];
    if(trabajo < 0 || trabajo >= MAX_TRABAJOS) return 0;

    if(Jugador[playerid][pVehTrabajo] != 0)
    {
        new viejo = IndiceVehiculo(Jugador[playerid][pVehTrabajo]);
        if(viejo != -1) LiberarSlotVehiculo(viejo);
        DestroyVehicle(Jugador[playerid][pVehTrabajo]);
        Jugador[playerid][pVehTrabajo] = 0;
    }

    new Float:vx = Trabajo[trabajo][trX] + 4.0;
    new Float:vy = Trabajo[trabajo][trY];
    new Float:vz = Trabajo[trabajo][trZ];

    new vid = CreateVehicle(Trabajo[trabajo][trVehiculo], vx, vy, vz, Trabajo[trabajo][trA],
        Trabajo[trabajo][trColor1], Trabajo[trabajo][trColor2], -1);

    if(vid == 0 || vid == INVALID_VEHICLE_ID)
    {
        SendClientMessage(playerid, C_ERROR, "[Trabajo] No se pudo crear el vehiculo de trabajo.");
        return 0;
    }

    new indice = RegistrarVehiculoTemporal(vid, VEH_TRABAJO, playerid, Trabajo[trabajo][trVehiculo]);
    SetVehicleNumberPlate(vid, "TRABAJO");
    PutPlayerInVehicle(playerid, vid, 0);
    SetVehicleHealth(vid, 1000.0);

    if(indice != -1) format(Vehiculo[indice][vPlaca], LONG_PLACA, "TRABAJO");

    return 1;
}

TerminarTrabajo(playerid, bool:mensaje)
{
    if(Jugador[playerid][pVehTrabajo] != 0)
    {
        new indice = IndiceVehiculo(Jugador[playerid][pVehTrabajo]);
        if(indice != -1) LiberarSlotVehiculo(indice);
        DestroyVehicle(Jugador[playerid][pVehTrabajo]);
        Jugador[playerid][pVehTrabajo] = 0;
    }

    Jugador[playerid][pTrabajando] = false;
    Jugador[playerid][pCarga] = 0;
    Jugador[playerid][pFase] = FASE_RECOGER;

    if(IsPlayerConnected(playerid))
    {
        DisablePlayerCheckpoint(playerid);
        TextDrawHideForPlayer(playerid, tdTrabajo);

        if(mensaje) SendClientMessage(playerid, C_TRABAJO, "[Trabajo] Dejaste el turno de trabajo.");
    }
    return 1;
}

/* --------------------------------------------------------------------------
 *  Puntos y pago
 * ------------------------------------------------------------------------ */

SiguientePuntoTrabajo(playerid)
{
    new trabajo = Jugador[playerid][pTrabajo];
    if(trabajo == TRABAJO_NINGUNO) return 0;

    new Float:x, Float:y, Float:z;
    new mensaje[192];

    if(trabajo == TRABAJO_MECANICO)
    {
        SetPlayerCheckpoint(playerid, Trabajo[trabajo][trX], Trabajo[trabajo][trY], Trabajo[trabajo][trZ], 4.0);
        return 1;
    }

    if(Trabajo[trabajo][trTipo] == 1)
    {
        /* trabajo de recoleccion: basurero y minero */
        if(Jugador[playerid][pCarga] >= CARGA_MAXIMA)
        {
            Jugador[playerid][pFase] = FASE_VENDER;
            x = Trabajo[trabajo][trX];
            y = Trabajo[trabajo][trY];
            z = Trabajo[trabajo][trZ];
            format(mensaje, sizeof(mensaje), "[Trabajo] Carga completa (%d/%d). Lleva todo al deposito marcado.",
                Jugador[playerid][pCarga], CARGA_MAXIMA);
        }
        else
        {
            new cantidad = CantidadPuntos(trabajo);
            new punto = random(cantidad);
            for(new i = 0; i < 10 && punto == Jugador[playerid][pPunto] && cantidad > 1; i++) punto = random(cantidad);

            Jugador[playerid][pPunto] = punto;
            Jugador[playerid][pFase] = FASE_RECOGER;
            ObtenerPunto(trabajo, punto, x, y, z);

            format(mensaje, sizeof(mensaje), "[Trabajo] Ve al punto marcado para recoger (%d/%d).",
                Jugador[playerid][pCarga], CARGA_MAXIMA);
        }
    }
    else
    {
        /* trabajo de ruta: taxista, camionero, repartidor */
        new cantidad = CantidadPuntos(trabajo);
        new punto = random(cantidad);
        for(new i = 0; i < 10 && punto == Jugador[playerid][pPunto] && cantidad > 1; i++) punto = random(cantidad);

        Jugador[playerid][pPunto] = punto;
        ObtenerPunto(trabajo, punto, x, y, z);

        if(Jugador[playerid][pFase] == FASE_ENTREGAR)
            format(mensaje, sizeof(mensaje), "[Trabajo] Ahora lleva la carga al destino marcado.");
        else
            format(mensaje, sizeof(mensaje), "[Trabajo] Ve al punto marcado a buscar el pedido.");
    }

    SetPlayerCheckpoint(playerid, x, y, z, 6.0);
    SendClientMessage(playerid, C_TRABAJO, mensaje);
    return 1;
}

public OnPlayerEnterCheckpoint(playerid)
{
    if(!Jugador[playerid][pLogueado]) return 1;
    if(!Jugador[playerid][pTrabajando])
    {
        DisablePlayerCheckpoint(playerid);
        return 1;
    }

    new trabajo = Jugador[playerid][pTrabajo];
    if(trabajo == TRABAJO_NINGUNO || trabajo == TRABAJO_MECANICO) return 1;

    new Float:cx, Float:cy, Float:cz;
    GetPlayerPos(playerid, cx, cy, cz);

    if(Trabajo[trabajo][trTipo] == 1)
    {
        if(Jugador[playerid][pFase] == FASE_VENDER)
        {
            new pago = (Trabajo[trabajo][trPago] * 2) + (Jugador[playerid][pTrabajoNivel] * 10);
            new mensaje[128];
            format(mensaje, sizeof(mensaje), "Carga vendida (%d unidades)", Jugador[playerid][pCarga]);
            PagarTrabajo(playerid, pago, mensaje);
            Jugador[playerid][pCarga] = 0;
            Jugador[playerid][pFase] = FASE_RECOGER;
            PlayerPlaySound(playerid, 1052, cx, cy, cz);
            SiguientePuntoTrabajo(playerid);
        }
        else
        {
            Jugador[playerid][pCarga]++;
            PlayerPlaySound(playerid, 1052, cx, cy, cz);

            if(trabajo == TRABAJO_MINERO)
            {
                ApplyAnimation(playerid, "BOMBER", "BOM_Plant", 4.1, 0, 0, 0, 0, 0, 1);
            }

            if(Jugador[playerid][pCarga] >= CARGA_MAXIMA)
            {
                SiguientePuntoTrabajo(playerid);
            }
            else
            {
                new parcial = Trabajo[trabajo][trPago] / 4;
                if(parcial < 10) parcial = 10;
                PagarTrabajo(playerid, parcial, "Material recogido");
                Jugador[playerid][pPunto] = -1;
                SiguientePuntoTrabajo(playerid);
            }
        }
    }
    else
    {
        if(Jugador[playerid][pFase] == FASE_ENTREGAR)
        {
            new pago = Trabajo[trabajo][trPago] + (Jugador[playerid][pTrabajoNivel] * 15);
            PagarTrabajo(playerid, pago, "Entrega completada");
            Jugador[playerid][pFase] = FASE_RECOGER;
            Jugador[playerid][pPunto] = -1;
            PlayerPlaySound(playerid, 1052, cx, cy, cz);
            SiguientePuntoTrabajo(playerid);
        }
        else
        {
            Jugador[playerid][pFase] = FASE_ENTREGAR;
            Jugador[playerid][pPunto] = -1;
            PlayerPlaySound(playerid, 1052, cx, cy, cz);
            SendClientMessage(playerid, C_TRABAJO, "[Trabajo] Pedido recogido, ahora a entregarlo.");
            SiguientePuntoTrabajo(playerid);
        }
    }

    MostrarEstadoTrabajo(playerid);
    return 1;
}

PagarTrabajo(playerid, cantidad, const motivo[])
{
    if(cantidad < 1) cantidad = 1;

    DarDinero(playerid, cantidad);
    Jugador[playerid][pGanancia] += cantidad;
    Jugador[playerid][pTrabajoGanado] += cantidad;
    Jugador[playerid][pTrabajoExp]++;

    new texto[32], texto2[32], mensaje[192];
    FormatearDinero(cantidad, texto, sizeof(texto));
    FormatearDinero(Jugador[playerid][pGanancia], texto2, sizeof(texto2));
    format(mensaje, sizeof(mensaje), "[Trabajo] %s: +%s (turno: %s)", motivo, texto, texto2);
    SendClientMessage(playerid, C_TRABAJO, mensaje);

    new necesario = Jugador[playerid][pTrabajoNivel] * 10;
    if(Jugador[playerid][pTrabajoExp] >= necesario)
    {
        Jugador[playerid][pTrabajoExp] = 0;
        Jugador[playerid][pTrabajoNivel]++;

        format(mensaje, sizeof(mensaje), "[Trabajo] Subiste a nivel %d como %s. Tus pagos aumentaron.",
            Jugador[playerid][pTrabajoNivel], Trabajo[Jugador[playerid][pTrabajo]][trNombre]);
        SendClientMessage(playerid, C_OK, mensaje);
        GameTextForPlayer(playerid, "~g~Subiste de nivel", 4000, 3);
    }

    return 1;
}

MostrarEstadoTrabajo(playerid)
{
    if(!Jugador[playerid][pLogueado]) return 1;

    if(!Jugador[playerid][pTrabajando] || Jugador[playerid][pTrabajo] == TRABAJO_NINGUNO)
    {
        TextDrawHideForPlayer(playerid, tdTrabajo);
        return 1;
    }

    new trabajo = Jugador[playerid][pTrabajo];
    new dinero[32], texto[160], fase[48];

    FormatearDinero(Jugador[playerid][pGanancia], dinero, sizeof(dinero));

    if(trabajo == TRABAJO_MECANICO)
        format(fase, sizeof(fase), "esperando pedidos");
    else if(Trabajo[trabajo][trTipo] == 1)
        format(fase, sizeof(fase), "carga %d/%d", Jugador[playerid][pCarga], CARGA_MAXIMA);
    else
        format(fase, sizeof(fase), "%s", Jugador[playerid][pFase] == FASE_ENTREGAR ? "entregando" : "buscando pedido");

    format(texto, sizeof(texto), "%s | Nivel %d | %s | Turno: %s",
        Trabajo[trabajo][trNombre], Jugador[playerid][pTrabajoNivel], fase, dinero);

    TextDrawSetString(tdTrabajo, texto);
    TextDrawShowForPlayer(playerid, tdTrabajo);
    return 1;
}

DetallesTrabajo(playerid)
{
    if(Jugador[playerid][pTrabajo] == TRABAJO_NINGUNO)
    {
        SendClientMessage(playerid, C_TRABAJO, "[Trabajo] No tienes trabajo. Usa /trabajos para conseguir uno.");
        return 1;
    }

    new trabajo = Jugador[playerid][pTrabajo];
    new mensaje[192], dinero[32], dinero2[32];

    FormatearDinero(Jugador[playerid][pGanancia], dinero, sizeof(dinero));
    FormatearDinero(Jugador[playerid][pTrabajoGanado], dinero2, sizeof(dinero2));

    format(mensaje, sizeof(mensaje), "[Trabajo] %s - nivel %d (experiencia %d/%d)",
        Trabajo[trabajo][trNombre], Jugador[playerid][pTrabajoNivel],
        Jugador[playerid][pTrabajoExp], Jugador[playerid][pTrabajoNivel] * 10);
    SendClientMessage(playerid, C_TRABAJO, mensaje);

    format(mensaje, sizeof(mensaje), "[Trabajo] Ganado en este turno: %s | Total historico: %s", dinero, dinero2);
    SendClientMessage(playerid, C_TRABAJO, mensaje);

    if(!Jugador[playerid][pTrabajando])
        SendClientMessage(playerid, C_AVISO, "[Trabajo] No estas en turno. Usa /trabajos para empezar.");
    else if(Trabajo[trabajo][trTipo] == 1)
    {
        format(mensaje, sizeof(mensaje), "[Trabajo] Carga actual: %d/%d", Jugador[playerid][pCarga], CARGA_MAXIMA);
        SendClientMessage(playerid, C_TRABAJO, mensaje);
    }

    MostrarEstadoTrabajo(playerid);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Mecanicos: pedidos de asistencia
 * ------------------------------------------------------------------------ */

EsJugadorMecanico(playerid)
{
    if(!Jugador[playerid][pLogueado]) return 0;
    if(Jugador[playerid][pTrabajo] != TRABAJO_MECANICO) return 0;
    return 1;
}

BuscarAsistenciaLibre()
{
    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(Asistencia[i][asActiva] == 0) return i;
    }
    return -1;
}

NuevaAsistencia(playerid)
{
    if(!IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, C_ERROR, "[Asistencia] Debes estar dentro de tu vehiculo para pedir ayuda.");
        return 1;
    }

    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(Asistencia[i][asActiva] && Asistencia[i][asJugador] == playerid)
        {
            SendClientMessage(playerid, C_AVISO, "[Asistencia] Ya tienes un pedido activo, espera a un mecanico.");
            return 1;
        }
    }

    new hueco = BuscarAsistenciaLibre();
    if(hueco == -1)
    {
        SendClientMessage(playerid, C_ERROR, "[Asistencia] Todos los mecanicos estan ocupados, intenta mas tarde.");
        return 1;
    }

    new vehiculo = GetPlayerVehicleID(playerid);
    new Float:vx, Float:vy, Float:vz;
    GetVehiclePos(vehiculo, vx, vy, vz);

    Asistencia[hueco][asActiva] = 1;
    Asistencia[hueco][asJugador] = playerid;
    format(Asistencia[hueco][asNombre], LONG_USUARIO, "%s", Jugador[playerid][pNombre]);
    Asistencia[hueco][asX] = vx;
    Asistencia[hueco][asY] = vy;
    Asistencia[hueco][asZ] = vz;

    SendClientMessage(playerid, C_OK, "[Asistencia] Pedido enviado. Un mecanico va en camino, espera cerca del vehiculo.");

    new mensaje[160];
    format(mensaje, sizeof(mensaje), "[Asistencia] %s (ID %d) necesita un mecanico. Usa /asistencias y /reparar.",
        Jugador[playerid][pNombre], playerid);
    EnviarMensajeTrabajo(mensaje, C_TRABAJO);
    return 1;
}

VerificarAsistencias(playerid)
{
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(!Asistencia[i][asActiva]) continue;

        new Float:distancia = DistanciaPuntos(px, py, pz,
            Asistencia[i][asX], Asistencia[i][asY], Asistencia[i][asZ]);

        if(distancia < 400.0)
        {
            SetPlayerMapIcon(playerid, 30 + i, Asistencia[i][asX], Asistencia[i][asY], Asistencia[i][asZ],
                19, 0xFF6600FF, MAPICON_LOCAL_CHECKPOINT);
        }
        else
        {
            RemovePlayerMapIcon(playerid, 30 + i);
        }

        if(distancia < 15.0 && gTick - gUltimoAvisoAsistencia[playerid] > 20)
        {
            gUltimoAvisoAsistencia[playerid] = gTick;
            new mensaje[128];
            format(mensaje, sizeof(mensaje), "[Asistencia] Estas junto al pedido de %s. Usa /reparar.", Asistencia[i][asNombre]);
            SendClientMessage(playerid, C_TRABAJO, mensaje);
        }
    }
    return 1;
}

RepararAsistencia(playerid)
{
    if(!EsJugadorMecanico(playerid))
    {
        SendClientMessage(playerid, C_ERROR, "[Mecanico] Solo los mecanicos en turno pueden reparar.");
        return 1;
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new encontrado = -1;
    new Float:mejor = 1000000.0;

    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(!Asistencia[i][asActiva]) continue;
        new Float:d = DistanciaPuntos(px, py, pz, Asistencia[i][asX], Asistencia[i][asY], Asistencia[i][asZ]);
        if(d < mejor) { mejor = d; encontrado = i; }
    }

    if(encontrado == -1 || mejor > 25.0)
    {
        SendClientMessage(playerid, C_ERROR, "[Mecanico] No hay ningun pedido de asistencia cerca de ti.");
        return 1;
    }

    new objetivo = Asistencia[encontrado][asJugador];

    if(!IsPlayerConnected(objetivo) || !Jugador[objetivo][pLogueado])
    {
        EliminarAsistencia(encontrado);
        SendClientMessage(playerid, C_AVISO, "[Mecanico] El jugador ya no esta conectado, pedido cancelado.");
        return 1;
    }

    if(!IsPlayerInAnyVehicle(objetivo))
    {
        EliminarAsistencia(encontrado);
        SendClientMessage(playerid, C_AVISO, "[Mecanico] El jugador ya no esta en un vehiculo, pedido cancelado.");
        return 1;
    }

    new vehiculo = GetPlayerVehicleID(objetivo);
    SetVehicleHealth(vehiculo, 1000.0);
    RepairVehicle(vehiculo);

    new Float:vx, Float:vy, Float:vz;
    GetVehiclePos(vehiculo, vx, vy, vz);
    PlayerPlaySound(playerid, 1133, vx, vy, vz);
    PlayerPlaySound(objetivo, 1133, vx, vy, vz);

    new pago = Trabajo[TRABAJO_MECANICO][trPago] + (Jugador[playerid][pTrabajoNivel] * 20);
    PagarTrabajo(playerid, pago, "Vehiculo reparado");

    new mensaje[160];
    format(mensaje, sizeof(mensaje), "[Mecanico] %s reparo tu vehiculo.", Jugador[playerid][pNombre]);
    SendClientMessage(objetivo, C_OK, mensaje);

    EliminarAsistencia(encontrado);
    return 1;
}

MostrarAsistencias(playerid)
{
    new lista[512], cantidad = 0, fila[128];

    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(!Asistencia[i][asActiva]) continue;
        format(fila, sizeof(fila), "%s (ID %d) - posicion %.0f, %.0f, %.0f\n",
            Asistencia[i][asNombre], Asistencia[i][asJugador],
            Asistencia[i][asX], Asistencia[i][asY], Asistencia[i][asZ]);
        strcat(lista, fila, sizeof(lista));
        cantidad++;
    }

    if(cantidad == 0)
    {
        SendClientMessage(playerid, C_INFO, "[Asistencia] No hay pedidos activos.");
        return 1;
    }

    ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX, "{FFCC00}Pedidos de asistencia", lista, "Cerrar", "");
    return 1;
}

EliminarAsistencia(indice)
{
    if(indice < 0 || indice >= MAX_ASISTENCIAS) return 0;

    Asistencia[indice][asActiva] = 0;
    Asistencia[indice][asJugador] = INVALID_PLAYER_ID;
    Asistencia[indice][asNombre][0] = EOS;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(Jugador[i][pConectado] && Jugador[i][pLogueado]) RemovePlayerMapIcon(i, 30 + indice);
    }
    return 1;
}

EliminarAsistenciasJugador(playerid)
{
    for(new i = 0; i < MAX_ASISTENCIAS; i++)
    {
        if(Asistencia[i][asActiva] && Asistencia[i][asJugador] == playerid) EliminarAsistencia(i);
    }
    return 1;
}

EnviarMensajeTrabajo(const mensaje[], color)
{
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(EsJugadorMecanico(i)) SendClientMessage(i, color, mensaje);
    }
    return 1;
}

/* --------------------------------------------------------------------------
 *  Vehiculos de trabajo destruidos
 * ------------------------------------------------------------------------ */

public OnVehicleDeath(vehicleid, killerid)
{
    new indice = IndiceVehiculo(vehicleid);
    if(indice == -1) return 1;

    new tipo = Vehiculo[indice][vTipo];
    new jugador = Vehiculo[indice][vJugador];
    new jugadorValido = (jugador >= 0 && jugador < MAX_PLAYERS);

    if(tipo == VEH_TRABAJO)
    {
        if(jugadorValido && IsPlayerConnected(jugador) && Jugador[jugador][pLogueado] && Jugador[jugador][pTrabajando])
        {
            SendClientMessage(jugador, C_TRABAJO, "[Trabajo] Tu vehiculo quedo destruido, te damos uno nuevo.");
            LiberarSlotVehiculo(indice);
            DestroyVehicle(vehicleid);
            Jugador[jugador][pVehTrabajo] = 0;
            SetTimerEx("TimerVehiculoTrabajo", 3000, false, "ii", jugador, Jugador[jugador][pToken]);
        }
        else
        {
            LiberarSlotVehiculo(indice);
            DestroyVehicle(vehicleid);
        }
    }
    else if(tipo == VEH_PRUEBA)
    {
        if(jugadorValido && IsPlayerConnected(jugador))
        {
            SendClientMessage(jugador, C_AVISO, "[Concesionario] El vehiculo de prueba quedo destruido.");
            if(Jugador[jugador][pVehPrueba] == vehicleid) Jugador[jugador][pVehPrueba] = 0;
        }
        LiberarSlotVehiculo(indice);
        DestroyVehicle(vehicleid);
    }
    else if(tipo == VEH_PROPIO)
    {
        Vehiculo[indice][vSalud] = 250.0;

        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(Jugador[i][pLogueado] && strcmp(Vehiculo[indice][vPropietario], Jugador[i][pCuenta], false) == 0)
            {
                SendClientMessage(i, C_AVISO, "[Vehiculo] Uno de tus vehiculos quedo destruido. Aparecera en su ultimo lugar guardado al reconectar.");
            }
        }
    }

    #pragma unused killerid
    return 1;
}

public OnPlayerStateChange(playerid, newstate, oldstate)
{
    if(!Jugador[playerid][pLogueado]) return 1;

    if(oldstate == PLAYER_STATE_DRIVER || oldstate == PLAYER_STATE_PASSENGER)
    {
        if(Jugador[playerid][pVehPrueba] != 0)
        {
            /* nada: puede volver a subir */
        }
    }

    if(newstate == PLAYER_STATE_DRIVER)
    {
        new vehiculo = GetPlayerVehicleID(playerid);
        new indice = IndiceVehiculo(vehiculo);
        if(indice != -1 && Vehiculo[indice][vTipo] == VEH_PROPIO && Vehiculo[indice][vCerrado])
        {
            new mensaje[128];
            format(mensaje, sizeof(mensaje), "[Vehiculo] Estaba cerrado, lo abriste con tu llave (placa %s).", Vehiculo[indice][vPlaca]);
            SendClientMessage(playerid, C_INFO, mensaje);
        }
    }

    return 1;
}

public TimerVehiculoTrabajo(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;
    if(!Jugador[playerid][pLogueado] || !Jugador[playerid][pTrabajando]) return 1;

    CrearVehiculoTrabajo(playerid);
    SiguientePuntoTrabajo(playerid);
    return 1;
}

/* ==========================================================================
 *  06. VEHICULOS PROPIOS Y CONCESIONARIO
 * ========================================================================== */

/* --------------------------------------------------------------------------
 *  Utilidades de la tabla de vehiculos
 * ------------------------------------------------------------------------ */

IndiceVehiculo(vehicleid)
{
    if(vehicleid == 0 || vehicleid == INVALID_VEHICLE_ID) return -1;

    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vID] == vehicleid) return i;
    }
    return -1;
}

BuscarSlotVehiculoLibre()
{
    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vID] == 0) return i;
    }
    return -1;
}

LiberarSlotVehiculo(indice)
{
    if(indice < 0 || indice >= MAX_VEH_PROPIOS) return 0;

    Vehiculo[indice][vID]           = 0;
    Vehiculo[indice][vDB]           = 0;
    Vehiculo[indice][vTipo]         = VEH_LIBRE;
    Vehiculo[indice][vJugador]      = INVALID_PLAYER_ID;
    Vehiculo[indice][vModelo]       = 0;
    Vehiculo[indice][vColor1]       = 1;
    Vehiculo[indice][vColor2]       = 1;
    Vehiculo[indice][vPropietario][0] = EOS;
    Vehiculo[indice][vPlaca][0]     = EOS;
    Vehiculo[indice][vKm]           = 0.0;
    Vehiculo[indice][vSalud]        = 1000.0;
    Vehiculo[indice][vCombustible]  = 100.0;
    Vehiculo[indice][vPosX]         = 0.0;
    Vehiculo[indice][vPosY]         = 0.0;
    Vehiculo[indice][vPosZ]         = 0.0;
    Vehiculo[indice][vAngulo]       = 0.0;
    Vehiculo[indice][vPrevX]        = 0.0;
    Vehiculo[indice][vPrevY]        = 0.0;
    Vehiculo[indice][vPrevZ]        = 0.0;
    Vehiculo[indice][vCerrado]      = 0;
    Vehiculo[indice][vBloqueado]    = 0;
    Vehiculo[indice][vInterior]     = 0;
    Vehiculo[indice][vMundo]        = 0;
    return 1;
}

RegistrarVehiculoTemporal(vehiculo, tipo, jugador, modelo)
{
    new slot = BuscarSlotVehiculoLibre();
    if(slot == -1) return -1;

    Vehiculo[slot][vID]       = vehiculo;
    Vehiculo[slot][vDB]       = 0;
    Vehiculo[slot][vTipo]     = tipo;
    Vehiculo[slot][vJugador]  = jugador;
    Vehiculo[slot][vModelo]   = modelo;
    Vehiculo[slot][vSalud]    = 1000.0;
    if(jugador >= 0 && jugador < MAX_PLAYERS)
        format(Vehiculo[slot][vPropietario], LONG_USUARIO, "%s", Jugador[jugador][pCuenta]);
    else
        format(Vehiculo[slot][vPropietario], LONG_USUARIO, "%s", NOMBRE_SERVIDOR);

    return slot;
}

ContarVehiculosJugador(playerid)
{
    new total = 0;
    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vTipo] != VEH_PROPIO) continue;
        if(strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) == 0) total++;
    }
    return total;
}

NombreModelo(modelo, dest[], longitud)
{
    for(new i = 0; i < MAX_CATALOGO; i++)
    {
        if(gCatModelo[i] == modelo)
        {
            format(dest, longitud, "%s", gCatNombre[i]);
            return 1;
        }
    }

    switch(modelo)
    {
        case 408: format(dest, longitud, "Trashmaster");
        case 420: format(dest, longitud, "Taxi");
        case 462: format(dest, longitud, "Faggio");
        case 478: format(dest, longitud, "Walton");
        case 515: format(dest, longitud, "Roadtrain");
        case 525: format(dest, longitud, "Towtruck");
        default:  format(dest, longitud, "Vehiculo %d", modelo);
    }
    return 1;
}

ValorModelo(modelo)
{
    for(new i = 0; i < MAX_CATALOGO; i++)
    {
        if(gCatModelo[i] == modelo) return gCatPrecio[i];
    }
    return 25000;
}

GenerarPlaca(dest[])
{
    static const letras[] = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    new placa[LONG_PLACA];

    placa[0] = 'X';
    placa[1] = 'R';
    placa[2] = 'P';
    placa[3] = letras[random(sizeof(letras) - 1)];
    placa[4] = letras[random(sizeof(letras) - 1)];
    placa[5] = '-';
    placa[6] = '0' + random(10);
    placa[7] = '0' + random(10);
    placa[8] = '0' + random(10);
    placa[9] = EOS;

    format(dest, LONG_PLACA, "%s", placa);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Carga de vehiculos al iniciar sesion
 * ------------------------------------------------------------------------ */

CargarVehiculosJugador(playerid)
{
    if(!gDBActiva) return 0;

    new query[192];
    mysql_format(DB, query, sizeof(query),
        "SELECT * FROM `vehiculos` WHERE `propietario`='%e' ORDER BY `id` ASC LIMIT %d",
        Jugador[playerid][pCuenta], MAX_VEH_JUGADOR);

    mysql_tquery(DB, query, "CB_CargarVehiculos", "ii", playerid, Jugador[playerid][pToken]);
    return 1;
}

public CB_CargarVehiculos(playerid, token)
{
    if(!TokenValido(playerid, token)) return 1;

    new filas;
    cache_get_row_count(filas);

    new creados = 0;

    for(new fila = 0; fila < filas; fila++)
    {
        new slot = BuscarSlotVehiculoLibre();
        if(slot == -1) break;

        new modelo;
        cache_get_value_name_int(fila, "modelo", modelo);

        if(modelo < 400 || modelo > 611) continue;

        cache_get_value_name_int(fila, "id", Vehiculo[slot][vDB]);
        cache_get_value_name_int(fila, "color1", Vehiculo[slot][vColor1]);
        cache_get_value_name_int(fila, "color2", Vehiculo[slot][vColor2]);
        cache_get_value_name_int(fila, "interior", Vehiculo[slot][vInterior]);
        cache_get_value_name_int(fila, "mundo", Vehiculo[slot][vMundo]);
        cache_get_value_name_int(fila, "cerrado", Vehiculo[slot][vCerrado]);
        cache_get_value_name_int(fila, "bloqueado", Vehiculo[slot][vBloqueado]);
        cache_get_value_name_float(fila, "km", Vehiculo[slot][vKm]);
        cache_get_value_name_float(fila, "salud", Vehiculo[slot][vSalud]);
        cache_get_value_name_float(fila, "combustible", Vehiculo[slot][vCombustible]);
        cache_get_value_name_float(fila, "pos_x", Vehiculo[slot][vPosX]);
        cache_get_value_name_float(fila, "pos_y", Vehiculo[slot][vPosY]);
        cache_get_value_name_float(fila, "pos_z", Vehiculo[slot][vPosZ]);
        cache_get_value_name_float(fila, "angulo", Vehiculo[slot][vAngulo]);
        cache_get_value_name(fila, "placa", Vehiculo[slot][vPlaca], LONG_PLACA);
        cache_get_value_name(fila, "propietario", Vehiculo[slot][vPropietario], LONG_USUARIO);

        if(Vehiculo[slot][vSalud] < 250.0) Vehiculo[slot][vSalud] = 250.0;

        /* si nunca fue estacionado, aparece cerca del jugador */
        if(Vehiculo[slot][vPosX] == 0.0 && Vehiculo[slot][vPosY] == 0.0)
        {
            Vehiculo[slot][vPosX] = Jugador[playerid][pX] + 3.0;
            Vehiculo[slot][vPosY] = Jugador[playerid][pY];
            Vehiculo[slot][vPosZ] = Jugador[playerid][pZ];
            Vehiculo[slot][vAngulo] = Jugador[playerid][pAngulo];
        }

        new vid = CreateVehicle(modelo, Vehiculo[slot][vPosX], Vehiculo[slot][vPosY],
            Vehiculo[slot][vPosZ], Vehiculo[slot][vAngulo],
            Vehiculo[slot][vColor1], Vehiculo[slot][vColor2], -1);

        if(vid == 0 || vid == INVALID_VEHICLE_ID)
        {
            LiberarSlotVehiculo(slot);
            continue;
        }

        Vehiculo[slot][vID]      = vid;
        Vehiculo[slot][vTipo]    = VEH_PROPIO;
        Vehiculo[slot][vModelo]  = modelo;
        Vehiculo[slot][vJugador] = playerid;

        SetVehicleNumberPlate(vid, Vehiculo[slot][vPlaca]);
        SetVehicleHealth(vid, Vehiculo[slot][vSalud]);
        LinkVehicleToInterior(vid, Vehiculo[slot][vInterior]);
        SetVehicleVirtualWorld(vid, Vehiculo[slot][vMundo]);
        BloquearVehiculo(vid, Vehiculo[slot][vCerrado] ? true : false);

        creados++;
    }

    if(creados > 0)
    {
        new mensaje[128];
        format(mensaje, sizeof(mensaje), "[Vehiculo] Tus %d vehiculo(s) aparecieron en su ultimo lugar guardado. Usa /vehiculos.", creados);
        SendClientMessage(playerid, C_INFO, mensaje);
    }

    return 1;
}

DestruirVehiculosJugador(playerid)
{
    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vTipo] == VEH_LIBRE) continue;

        new esDeEl = false;

        if(Vehiculo[i][vTipo] == VEH_PROPIO &&
           strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) == 0) esDeEl = true;

        if((Vehiculo[i][vTipo] == VEH_TRABAJO || Vehiculo[i][vTipo] == VEH_PRUEBA) &&
           Vehiculo[i][vJugador] == playerid) esDeEl = true;

        if(!esDeEl) continue;

        if(Vehiculo[i][vTipo] == VEH_PROPIO) GuardarVehiculo(i);

        if(Vehiculo[i][vID] != 0) DestroyVehicle(Vehiculo[i][vID]);
        LiberarSlotVehiculo(i);
    }

    Jugador[playerid][pVehTrabajo] = 0;
    Jugador[playerid][pVehPrueba] = 0;
    return 1;
}

GuardarVehiculo(indice)
{
    if(indice < 0 || indice >= MAX_VEH_PROPIOS) return 0;
    if(Vehiculo[indice][vTipo] != VEH_PROPIO) return 0;
    if(Vehiculo[indice][vDB] <= 0) return 0;
    if(!gDBActiva) return 0;

    new vehiculo = Vehiculo[indice][vID];

    if(vehiculo != 0)
    {
        new Float:x, Float:y, Float:z, Float:ang;
        GetVehiclePos(vehiculo, x, y, z);
        GetVehicleZAngle(vehiculo, ang);

        Vehiculo[indice][vPosX]     = x;
        Vehiculo[indice][vPosY]     = y;
        Vehiculo[indice][vPosZ]     = z;
        Vehiculo[indice][vAngulo]   = ang;
        Vehiculo[indice][vMundo]    = GetVehicleVirtualWorld(vehiculo);
        GetVehicleHealth(vehiculo, Vehiculo[indice][vSalud]);
    }

    new query[768];
    mysql_format(DB, query, sizeof(query),
        "UPDATE `vehiculos` SET `modelo`=%d,`color1`=%d,`color2`=%d,`placa`='%e',`km`=%f,`salud`=%f,`combustible`=%f,`interior`=%d,`mundo`=%d,`pos_x`=%f,`pos_y`=%f,`pos_z`=%f,`angulo`=%f,`cerrado`=%d,`bloqueado`=%d WHERE `id`=%d",
        Vehiculo[indice][vModelo], Vehiculo[indice][vColor1], Vehiculo[indice][vColor2],
        Vehiculo[indice][vPlaca], Vehiculo[indice][vKm], Vehiculo[indice][vSalud],
        Vehiculo[indice][vCombustible], Vehiculo[indice][vInterior], Vehiculo[indice][vMundo],
        Vehiculo[indice][vPosX], Vehiculo[indice][vPosY], Vehiculo[indice][vPosZ],
        Vehiculo[indice][vAngulo], Vehiculo[indice][vCerrado], Vehiculo[indice][vBloqueado],
        Vehiculo[indice][vDB]);

    mysql_pquery(DB, query, "", "");
    return 1;
}

EstacionarVehiculo(playerid)
{
    new vehiculo = GetPlayerVehicleID(playerid);
    new indice = IndiceVehiculo(vehiculo);

    if(vehiculo == 0 || indice == -1)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Debes estar dentro de un vehiculo para estacionarlo.");
        return 1;
    }

    if(Vehiculo[indice][vTipo] != VEH_PROPIO ||
       strcmp(Vehiculo[indice][vPropietario], Jugador[playerid][pCuenta], false) != 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Solo puedes estacionar tus propios vehiculos.");
        return 1;
    }

    if(GetPlayerVehicleSeat(playerid) != 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Debes estar conduciendo para estacionar.");
        return 1;
    }

    GuardarVehiculo(indice);

    new nombreVeh[32], mensaje[160];
    NombreModelo(Vehiculo[indice][vModelo], nombreVeh, sizeof(nombreVeh));
    format(mensaje, sizeof(mensaje), "[Vehiculo] %s (placa %s) estacionado y guardado.",
        nombreVeh, Vehiculo[indice][vPlaca]);
    SendClientMessage(playerid, C_OK, mensaje);
    GameTextForPlayer(playerid, "~g~Vehiculo estacionado", 3000, 3);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Partes del vehiculo
 * ------------------------------------------------------------------------ */

ToggleParteVehiculo(playerid, parte)
{
    new vehiculo = GetPlayerVehicleID(playerid);

    if(vehiculo == 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Debes estar dentro de un vehiculo.");
        return 1;
    }

    if(GetPlayerVehicleSeat(playerid) != 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Solo el conductor puede hacer eso.");
        return 1;
    }

    new indice = IndiceVehiculo(vehiculo);

    if(indice != -1 && Vehiculo[indice][vTipo] == VEH_EXHIBICION)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Este vehiculo es solo de exhibicion.");
        return 1;
    }

    new engine, lights, alarm, doors, bonnet, boot, objective;
    GetVehicleParamsEx(vehiculo, engine, lights, alarm, doors, bonnet, boot, objective);

    new nombre[24];
    new estado;

    switch(parte)
    {
        case 0: { estado = (engine == VEHICLE_PARAMS_ON) ? VEHICLE_PARAMS_OFF : VEHICLE_PARAMS_ON;  engine = estado; nombre = "motor"; }
        case 1: { estado = (lights == VEHICLE_PARAMS_ON) ? VEHICLE_PARAMS_OFF : VEHICLE_PARAMS_ON;  lights = estado; nombre = "luces"; }
        case 2: { estado = (bonnet == VEHICLE_PARAMS_ON) ? VEHICLE_PARAMS_OFF : VEHICLE_PARAMS_ON;  bonnet = estado; nombre = "capot"; }
        case 3: { estado = (doors == VEHICLE_PARAMS_ON) ? VEHICLE_PARAMS_OFF : VEHICLE_PARAMS_ON;   doors = estado;  nombre = "puertas"; }
        case 4: { estado = (boot == VEHICLE_PARAMS_ON) ? VEHICLE_PARAMS_OFF : VEHICLE_PARAMS_ON;    boot = estado;   nombre = "baul"; }
        default: return 1;
    }

    SetVehicleParamsEx(vehiculo, engine, lights, alarm, doors, bonnet, boot, objective);

    new Float:vx, Float:vy, Float:vz;
    GetVehiclePos(vehiculo, vx, vy, vz);
    PlayerPlaySound(playerid, 1052, vx, vy, vz);

    new mensaje[128];
    format(mensaje, sizeof(mensaje), "[Vehiculo] %s: %s", nombre, (estado == VEHICLE_PARAMS_ON) ? "activado" : "desactivado");
    SendClientMessage(playerid, C_INFO, mensaje);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Dialogo de vehiculos propios
 * ------------------------------------------------------------------------ */

MostrarDialogoVehiculos(playerid)
{
    new lista[1024], fila[192], nombre[32], km[32], numero = 0;

    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vTipo] != VEH_PROPIO) continue;
        if(strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) != 0) continue;

        numero++;
        NombreModelo(Vehiculo[i][vModelo], nombre, sizeof(nombre));
        format(km, sizeof(km), "%.1f", Vehiculo[i][vKm]);

        format(fila, sizeof(fila), "%d. %s | placa %s | %s km | %s\n",
            numero, nombre, Vehiculo[i][vPlaca], km,
            Vehiculo[i][vCerrado] ? "cerrado" : "abierto");
        strcat(lista, fila, sizeof(lista));
    }

    if(numero == 0)
    {
        SendClientMessage(playerid, C_AVISO, "[Vehiculo] No tienes vehiculos. Compra uno en el concesionario con /comprar.");
        return 1;
    }

    strcat(lista, "\n{FFFFFF}Selecciona uno para ver los detalles. Para vender usa /vender [numero].", sizeof(lista));

    ShowPlayerDialog(playerid, DLG_VEHICULOS, DIALOG_STYLE_LIST,
        "{FFCC00}Mis vehiculos", lista, "Ver", "Cerrar");
    return 1;
}

MostrarInfoVehiculo(playerid, indice)
{
    if(indice < 0 || indice >= MAX_VEH_PROPIOS) return 0;
    if(Vehiculo[indice][vTipo] != VEH_PROPIO) return 0;

    new nombre[32], km[32], salud[32], mensaje[256];
    NombreModelo(Vehiculo[indice][vModelo], nombre, sizeof(nombre));
    format(km, sizeof(km), "%.1f", Vehiculo[indice][vKm]);
    format(salud, sizeof(salud), "%.0f", Vehiculo[indice][vSalud]);

    format(mensaje, sizeof(mensaje),
        "{FFCC00}%s{FFFFFF}\n\nPlaca: %s\nKilometros: %s km\nEstado del motor: %s / 1000\nColores: %d / %d\nUbicacion: %.0f, %.0f, %.0f\nCerrado: %s",
        nombre, Vehiculo[indice][vPlaca], km, salud,
        Vehiculo[indice][vColor1], Vehiculo[indice][vColor2],
        Vehiculo[indice][vPosX], Vehiculo[indice][vPosY], Vehiculo[indice][vPosZ],
        Vehiculo[indice][vCerrado] ? "si" : "no");

    ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX, "{FFCC00}Detalle del vehiculo", mensaje, "Cerrar", "");
    return 1;
}

VenderVehiculo(playerid, indice)
{
    if(!IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, C_AVISO, "[Vehiculo] Subete al vehiculo que quieres vender y escribe /vender [numero] otra vez.");
        return 1;
    }

    new vehiculo = GetPlayerVehicleID(playerid);
    if(vehiculo != Vehiculo[indice][vID])
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] Debes estar dentro del vehiculo que vas a vender.");
        return 1;
    }

    new valor = (ValorModelo(Vehiculo[indice][vModelo]) * PORCENTAJE_VENTA_ESTADO) / 100;
    new nombre[32], texto[32], mensaje[192];

    NombreModelo(Vehiculo[indice][vModelo], nombre, sizeof(nombre));
    FormatearDinero(valor, texto, sizeof(texto));
    format(mensaje, sizeof(mensaje), "[Vehiculo] Vendiste tu %s al estado por %s.", nombre, texto);
    SendClientMessage(playerid, C_DINERO, mensaje);

    DarDinero(playerid, valor);

    new query[192];
    mysql_format(DB, query, sizeof(query),
        "DELETE FROM `vehiculos` WHERE `id`=%d AND `propietario`='%e'",
        Vehiculo[indice][vDB], Jugador[playerid][pCuenta]);
    mysql_tquery(DB, query, "CB_EliminarVehiculo", "iii", playerid, Jugador[playerid][pToken], indice);

    DestroyVehicle(Vehiculo[indice][vID]);
    LiberarSlotVehiculo(indice);
    return 1;
}

public CB_EliminarVehiculo(playerid, token, vehiculo_id)
{
    if(!TokenValido(playerid, token)) return 1;

    if(cache_affected_rows() <= 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Vehiculo] No se pudo eliminar de la base de datos. Contacta a un administrador.");
        return 1;
    }

    new mensaje[128];
    format(mensaje, sizeof(mensaje), "[Vehiculo] El vehiculo #%d fue eliminado de tu cuenta.", vehiculo_id);
    SendClientMessage(playerid, C_OK, mensaje);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Concesionario
 * ------------------------------------------------------------------------ */

EsConcesionarioCercano(playerid, &indice)
{
    for(new i = 0; i < MAX_CONCESIONARIOS; i++)
    {
        if(IsPlayerInRangeOfPoint(playerid, 25.0, Concesionario[i][cnX], Concesionario[i][cnY], Concesionario[i][cnZ]))
        {
            indice = i;
            return 1;
        }
    }
    indice = -1;
    return 0;
}

MostrarCatalogo(playerid)
{
    new lista[1024], fila[160], precio[32];

    for(new i = 0; i < MAX_CATALOGO; i++)
    {
        FormatearDinero(gCatPrecio[i], precio, sizeof(precio));
        format(fila, sizeof(fila), "%s - %s\n", gCatNombre[i], precio);
        strcat(lista, fila, sizeof(lista));
    }

    strcat(lista, "\n{FFFFFF}Necesitas licencia de conducir y dinero en efectivo.", sizeof(lista));

    ShowPlayerDialog(playerid, DLG_CATALOGO, DIALOG_STYLE_LIST,
        "{FFCC00}Catalogo de vehiculos", lista, "Comprar", "Salir");
    return 1;
}

ComprarVehiculo(playerid, item)
{
    if(item < 0 || item >= MAX_CATALOGO) return 0;

    new indice = -1;
    if(!EsConcesionarioCercano(playerid, indice))
    {
        SendClientMessage(playerid, C_ERROR, "[Concesionario] Acercate al concesionario para comprar.");
        return 1;
    }

    if(!Jugador[playerid][pLicencia])
    {
        SendClientMessage(playerid, C_ERROR, "[Concesionario] Necesitas licencia de conducir. Comprala con /comprarlicencia.");
        return 1;
    }

    if(ContarVehiculosJugador(playerid) >= MAX_VEH_JUGADOR)
    {
        new mensaje[128];
        format(mensaje, sizeof(mensaje), "[Concesionario] Ya tienes el maximo de %d vehiculos. Vende alguno con /vender.", MAX_VEH_JUGADOR);
        SendClientMessage(playerid, C_ERROR, mensaje);
        return 1;
    }

    if(Jugador[playerid][pDinero] < gCatPrecio[item])
    {
        new precio[32], mensaje[128];
        FormatearDinero(gCatPrecio[item], precio, sizeof(precio));
        format(mensaje, sizeof(mensaje), "[Concesionario] El %s cuesta %s y no tienes suficiente efectivo.", gCatNombre[item], precio);
        SendClientMessage(playerid, C_ERROR, mensaje);
        return 1;
    }

    Jugador[playerid][pConcesionario] = indice;
    Jugador[playerid][pCatalogoSeleccionado] = item;

    QuitarDinero(playerid, gCatPrecio[item]);
    RegistrarVehiculoDB(playerid, item, indice);
    return 1;
}

RegistrarVehiculoDB(playerid, item, concesionario)
{
    new Float:px = Concesionario[concesionario][cnX] + 14.0;
    new Float:py = Concesionario[concesionario][cnY] + 4.0;
    new Float:pz = Concesionario[concesionario][cnZ];
    new Float:pa = Concesionario[concesionario][cnA];

    new query[512];
    mysql_format(DB, query, sizeof(query),
        "INSERT INTO `vehiculos` (`propietario`,`modelo`,`color1`,`color2`,`placa`,`km`,`salud`,`combustible`,`interior`,`mundo`,`pos_x`,`pos_y`,`pos_z`,`angulo`,`cerrado`) VALUES ('%e',%d,1,1,'PENDIENTE',0.0,1000.0,100.0,0,0,%f,%f,%f,%f,0)",
        Jugador[playerid][pCuenta], gCatModelo[item], px, py, pz, pa);

    mysql_tquery(DB, query, "CB_VehiculoCreado", "iiii", playerid, Jugador[playerid][pToken], item, gCatPrecio[item]);
    return 1;
}

public CB_VehiculoCreado(playerid, token, modelo_item, precio)
{
    if(!TokenValido(playerid, token)) return 1;

    new dbid = cache_insert_id();

    if(dbid <= 0)
    {
        DarDinero(playerid, precio);
        SendClientMessage(playerid, C_ERROR, "[Concesionario] Hubo un error al registrar el vehiculo, te devolvimos el dinero.");
        return 1;
    }

    new slot = BuscarSlotVehiculoLibre();

    if(slot == -1)
    {
        DarDinero(playerid, precio);
        SendClientMessage(playerid, C_ERROR, "[Concesionario] El servidor no tiene espacio para mas vehiculos, te devolvimos el dinero.");
        return 1;
    }

    new concesionario = Jugador[playerid][pConcesionario];
    if(concesionario < 0 || concesionario >= MAX_CONCESIONARIOS) concesionario = 0;

    new Float:px = Concesionario[concesionario][cnX] + 14.0;
    new Float:py = Concesionario[concesionario][cnY] + 4.0;
    new Float:pz = Concesionario[concesionario][cnZ];
    new Float:pa = Concesionario[concesionario][cnA];

    new modelo = gCatModelo[modelo_item];
    new color1 = random(120) + 1;
    new color2 = random(120) + 1;

    new vid = CreateVehicle(modelo, px, py, pz, pa, color1, color2, -1);

    if(vid == 0 || vid == INVALID_VEHICLE_ID)
    {
        DarDinero(playerid, precio);
        SendClientMessage(playerid, C_ERROR, "[Concesionario] No se pudo crear el vehiculo, te devolvimos el dinero.");
        return 1;
    }

    new placa[LONG_PLACA];
    GenerarPlaca(placa);

    Vehiculo[slot][vID]       = vid;
    Vehiculo[slot][vDB]       = dbid;
    Vehiculo[slot][vTipo]     = VEH_PROPIO;
    Vehiculo[slot][vModelo]   = modelo;
    Vehiculo[slot][vJugador]  = playerid;
    Vehiculo[slot][vColor1]   = color1;
    Vehiculo[slot][vColor2]   = color2;
    Vehiculo[slot][vKm]       = 0.0;
    Vehiculo[slot][vSalud]    = 1000.0;
    Vehiculo[slot][vCombustible] = 100.0;
    Vehiculo[slot][vPosX]     = px;
    Vehiculo[slot][vPosY]     = py;
    Vehiculo[slot][vPosZ]     = pz;
    Vehiculo[slot][vAngulo]   = pa;
    Vehiculo[slot][vCerrado]  = 0;
    Vehiculo[slot][vInterior] = 0;
    Vehiculo[slot][vMundo]    = 0;
    format(Vehiculo[slot][vPlaca], LONG_PLACA, "%s", placa);
    format(Vehiculo[slot][vPropietario], LONG_USUARIO, "%s", Jugador[playerid][pCuenta]);

    SetVehicleNumberPlate(vid, placa);
    SetVehicleHealth(vid, 1000.0);

    /* la fila se inserto con valores provisorios: sincronizar placa y colores */
    new query[256];
    mysql_format(DB, query, sizeof(query),
        "UPDATE `vehiculos` SET `placa`='%e',`color1`=%d,`color2`=%d WHERE `id`=%d",
        Vehiculo[slot][vPlaca], color1, color2, dbid);
    mysql_pquery(DB, query, "", "");

    PutPlayerInVehicle(playerid, vid, 0);

    new precioTexto[32], mensaje[192], nombre[32];
    FormatearDinero(precio, precioTexto, sizeof(precioTexto));
    NombreModelo(modelo, nombre, sizeof(nombre));

    format(mensaje, sizeof(mensaje), "[Concesionario] Compraste un %s por %s. Placa: %s", nombre, precioTexto, placa);
    SendClientMessage(playerid, C_OK, mensaje);
    SendClientMessage(playerid, C_INFO, "[Vehiculo] Usa /estacionar para guardarlo, /cerrar para bloquearlo y /vehiculos para verlo.");

    format(mensaje, sizeof(mensaje), "~g~%s~n~~w~Placa ~y~%s", nombre, placa);
    GameTextForPlayer(playerid, mensaje, 6000, 3);

    return 1;
}

/* --------------------------------------------------------------------------
 *  Prueba de manejo
 * ------------------------------------------------------------------------ */

ProbarVehiculo(playerid, item)
{
    if(item < 0 || item >= MAX_CATALOGO) return 0;

    new indice = -1;
    if(!EsConcesionarioCercano(playerid, indice))
    {
        SendClientMessage(playerid, C_ERROR, "[Concesionario] Acercate al concesionario para probar un vehiculo.");
        return 1;
    }

    if(Jugador[playerid][pVehPrueba] != 0)
    {
        SendClientMessage(playerid, C_AVISO, "[Concesionario] Ya tienes un vehiculo de prueba. Usa /devolver.");
        return 1;
    }

    new Float:px = Concesionario[indice][cnX] + 18.0;
    new Float:py = Concesionario[indice][cnY] + 4.0;
    new Float:pz = Concesionario[indice][cnZ];
    new Float:pa = Concesionario[indice][cnA];

    new vid = CreateVehicle(gCatModelo[item], px, py, pz, pa, 1, 1, -1);
    if(vid == 0 || vid == INVALID_VEHICLE_ID)
    {
        SendClientMessage(playerid, C_ERROR, "[Concesionario] No se pudo crear el vehiculo de prueba.");
        return 1;
    }

    RegistrarVehiculoTemporal(vid, VEH_PRUEBA, playerid, gCatModelo[item]);
    SetVehicleNumberPlate(vid, "PRUEBA");

    Jugador[playerid][pVehPrueba] = vid;
    Jugador[playerid][pPruebaHasta] = gTick + TIEMPO_PRUEBA_VEH;

    PutPlayerInVehicle(playerid, vid, 0);

    new mensaje[160], tiempo[16];
    format(mensaje, sizeof(mensaje), "[Concesionario] Prueba de manejo de un %s. Tienes %s, despues se devuelve solo.",
        gCatNombre[item], TiempoTexto(TIEMPO_PRUEBA_VEH, tiempo, sizeof(tiempo)));
    SendClientMessage(playerid, C_INFO, mensaje);
    SendClientMessage(playerid, C_AVISO, "[Concesionario] Usa /devolver para terminarla antes.");

    SetTimerEx("TimerPruebaTerminada", TIEMPO_PRUEBA_VEH * 1000, false, "iii",
        playerid, Jugador[playerid][pToken], vid);
    return 1;
}

DevolverVehiculoPrueba(playerid)
{
    new vehiculo = Jugador[playerid][pVehPrueba];

    if(vehiculo == 0)
    {
        SendClientMessage(playerid, C_ERROR, "[Concesionario] No tienes ningun vehiculo de prueba.");
        return 1;
    }

    new indice = IndiceVehiculo(vehiculo);
    Jugador[playerid][pVehPrueba] = 0;

    if(indice != -1)
    {
        DestroyVehicle(vehiculo);
        LiberarSlotVehiculo(indice);
    }

    SendClientMessage(playerid, C_INFO, "[Concesionario] Vehiculo de prueba devuelto. Gracias por visitar el concesionario.");
    return 1;
}

public TimerPruebaTerminada(playerid, token, vehiculo)
{
    if(!TokenValido(playerid, token)) return 1;
    if(Jugador[playerid][pVehPrueba] != vehiculo) return 1;

    new indice = IndiceVehiculo(vehiculo);
    Jugador[playerid][pVehPrueba] = 0;

    if(indice != -1)
    {
        DestroyVehicle(vehiculo);
        LiberarSlotVehiculo(indice);
    }

    SendClientMessage(playerid, C_AVISO, "[Concesionario] Se termino tu prueba de manejo.");
    return 1;
}

/* --------------------------------------------------------------------------
 *  Pickups
 * ------------------------------------------------------------------------ */

public OnPlayerPickUpPickup(playerid, pickupid)
{
    if(!Jugador[playerid][pLogueado]) return 1;

    if(pickupid == gPickupLicencias)
    {
        if(Jugador[playerid][pLicencia])
            SendClientMessage(playerid, C_INFO, "[Licencia] Ya tienes licencia de conducir vigente.");
        else
            SendClientMessage(playerid, C_INFO, "[Licencia] Escribe /comprarlicencia para obtenerla ($5.000).");
        return 1;
    }

    if(pickupid == gPickupTrabajos)
    {
        MostrarDialogoTrabajos(playerid);
        return 1;
    }

    for(new i = 0; i < MAX_CONCESIONARIOS; i++)
    {
        if(pickupid == Concesionario[i][cnPickup])
        {
            SendClientMessage(playerid, C_INFO, "[Concesionario] Escribe /comprar para ver el catalogo o /probar para una prueba de manejo.");
            MostrarCatalogo(playerid);
            return 1;
        }
    }

    return 1;
}

/* --------------------------------------------------------------------------
 *  Ayudantes extra
 * ------------------------------------------------------------------------ */

SlotVehiculoPorNumero(playerid, numero)
{
    if(numero <= 0) return -1;

    new contador = 0;
    for(new i = 0; i < MAX_VEH_PROPIOS; i++)
    {
        if(Vehiculo[i][vTipo] != VEH_PROPIO) continue;
        if(strcmp(Vehiculo[i][vPropietario], Jugador[playerid][pCuenta], false) != 0) continue;
        contador++;
        if(contador == numero) return i;
    }
    return -1;
}

AcumularKilometros(playerid)
{
    if(GetPlayerVehicleSeat(playerid) != 0) return 0;

    new vehiculo = GetPlayerVehicleID(playerid);
    if(vehiculo == 0) return 0;

    new indice = IndiceVehiculo(vehiculo);
    if(indice == -1) return 0;
    if(Vehiculo[indice][vTipo] != VEH_PROPIO) return 0;

    new Float:x, Float:y, Float:z;
    GetVehiclePos(vehiculo, x, y, z);

    if(Vehiculo[indice][vPrevX] == 0.0 && Vehiculo[indice][vPrevY] == 0.0 && Vehiculo[indice][vPrevZ] == 0.0)
    {
        Vehiculo[indice][vPrevX] = x;
        Vehiculo[indice][vPrevY] = y;
        Vehiculo[indice][vPrevZ] = z;
        return 0;
    }

    new Float:distancia = DistanciaPuntos(x, y, z,
        Vehiculo[indice][vPrevX], Vehiculo[indice][vPrevY], Vehiculo[indice][vPrevZ]);

    if(distancia > 0.5 && distancia < 80.0) Vehiculo[indice][vKm] += (distancia / 1000.0);

    Vehiculo[indice][vPrevX] = x;
    Vehiculo[indice][vPrevY] = y;
    Vehiculo[indice][vPrevZ] = z;
    return 1;
}

/* ==========================================================================
 *  07. ADMINISTRACION, REPORTES Y DIALOGOS DE JUEGO
 * ========================================================================== */

new const gNivelAdmin[ADMIN_MAX + 1][24] =
{
    "Jugador",
    "Ayudante",
    "Moderador",
    "Administrador",
    "Administrador Jefe",
    "Dueno"
};

NivelAdminNombre(nivel, dest[], longitud)
{
    if(nivel < 0) nivel = 0;
    if(nivel > ADMIN_MAX) nivel = ADMIN_MAX;

    new texto[96];
    format(texto, sizeof(texto), "[Staff] Eres %s (nivel %d). Usa /acmds para ver los comandos.",
        gNivelAdmin[nivel], nivel);
    format(dest, longitud, "%s", texto);
    return 1;
}

EsAdmin(playerid, nivel)
{
    if(!Jugador[playerid][pConectado] || !Jugador[playerid][pLogueado]) return 0;
    if(IsPlayerAdmin(playerid)) return 1;      /* RCON */
    return Jugador[playerid][pAdmin] >= nivel;
}

EnviarAdmin(const mensaje[], color)
{
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;
        if(Jugador[i][pAdmin] > 0 || IsPlayerAdmin(i)) SendClientMessage(i, color, mensaje);
    }
    return 1;
}

RegistrarAdmin(const usuario[], const accion[], const detalle[])
{
    if(!gDBActiva) return 0;

    new query[512];
    mysql_format(DB, query, sizeof(query),
        "INSERT INTO `registros` (`usuario`,`accion`,`detalle`) VALUES ('%e','%e','%e')",
        usuario, accion, detalle);
    mysql_pquery(DB, query, "", "");
    return 1;
}

JugadoresOnline(dest[], longitud)
{
    new fila[160];
    dest[0] = EOS;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;

        new trabajo[24];
        if(Jugador[i][pTrabajo] == TRABAJO_NINGUNO) format(trabajo, sizeof(trabajo), "desempleado");
        else format(trabajo, sizeof(trabajo), "%s", Trabajo[Jugador[i][pTrabajo]][trNombre]);

        format(fila, sizeof(fila), "%d. %s | admin %d | %s\n", i, Jugador[i][pNombre], Jugador[i][pAdmin], trabajo);
        strcat(dest, fila, longitud);
    }

    if(dest[0] == EOS) format(dest, longitud, "No hay jugadores conectados.");
    return 1;
}

ObtenerIDPorNombre(const nombre[])
{
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;
        if(strfind(Jugador[i][pNombre], nombre, true) != -1) return i;
    }
    return INVALID_PLAYER_ID;
}

/* --------------------------------------------------------------------------
 *  Comandos de administracion
 * ------------------------------------------------------------------------ */

ComandosAdmin(playerid, const cmd[], const params[])
{
    new mensaje[256], pidx, texto[32];

    /* ------------------- lista de comandos ------------------- */
    if(!strcmp(cmd, "/acmds", true) || !strcmp(cmd, "/ayudaadmin", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        new lista[1024];
        strcat(lista, "{FFFFFF}Nivel 1 (Ayudante)\n", sizeof(lista));
        strcat(lista, "  /ir [id]  /traer [id]  /ver [id]  /kick [id] [razon]\n", sizeof(lista));
        strcat(lista, "  /mute [id] [min]  /unmute [id]  /reportes  /a [mensaje]\n", sizeof(lista));
        strcat(lista, "{FFFFFF}Nivel 2 (Moderador)\n", sizeof(lista));
        strcat(lista, "  /ban [id] [horas] [razon]  /unban [cuenta]\n", sizeof(lista));
        strcat(lista, "  /curar [id]  /armar [id] [arma] [balas]  /desarmar [id]\n", sizeof(lista));
        strcat(lista, "  /congelar [id]  /descongelar [id]  /slap [id]  /stats [id]\n", sizeof(lista));
        strcat(lista, "{FFFFFF}Nivel 3 (Administrador)\n", sizeof(lista));
        strcat(lista, "  /dardinero [id] [monto]  /skin [id] [skin]  /anunciar [texto]\n", sizeof(lista));
        strcat(lista, "  /guardartodos  /sethora [hora]  /setclima [id]\n", sizeof(lista));
        strcat(lista, "{FFFFFF}Nivel 4 (Jefe)\n", sizeof(lista));
        strcat(lista, "  /crearveh [modelo]  /borrarveh  /reparartodos\n", sizeof(lista));
        strcat(lista, "{FFFFFF}Nivel 5 (Dueno)\n", sizeof(lista));
        strcat(lista, "  /setadmin [id] [nivel]  /setnivel [id] [nivel]\n", sizeof(lista));

        ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX,
            "{FFCC00}Comandos de administracion", lista, "Cerrar", "");
        return 1;
    }

    /* ------------------- chat de administracion ------------------- */
    if(!strcmp(cmd, "/a", true) || !strcmp(cmd, "/admin", true))
    {
        if(!strcmp(cmd, "/admin", true) && strlen(params) == 0)
        {
            if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;
            MostrarDialogoAdmin(playerid);
            return 1;
        }

        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /a [mensaje]");
            return 1;
        }

        new nivel[24];
        NivelAdminNombreCorto(Jugador[playerid][pAdmin], nivel, sizeof(nivel));
        format(mensaje, sizeof(mensaje), "[Admin] %s (%s): %s", Jugador[playerid][pNombre], nivel, params);
        EnviarAdmin(mensaje, C_ADMIN);
        return 1;
    }

    /* ------------------- navegacion ------------------- */
    if(!strcmp(cmd, "/ir", true) || !strcmp(cmd, "/goto", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /ir [id o nombre]");
            return 1;
        }

        new Float:x, Float:y, Float:z;
        GetPlayerPos(id, x, y, z);
        SetPlayerInterior(playerid, GetPlayerInterior(id));
        SetPlayerVirtualWorld(playerid, GetPlayerVirtualWorld(id));
        SetPlayerPos(playerid, x + 1.5, y, z);

        format(mensaje, sizeof(mensaje), "[Staff] Fuiste hacia %s (ID %d).", Jugador[id][pNombre], id);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/traer", true) || !strcmp(cmd, "/bring", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /traer [id o nombre]");
            return 1;
        }

        new Float:x, Float:y, Float:z;
        GetPlayerPos(playerid, x, y, z);
        SetPlayerInterior(id, GetPlayerInterior(playerid));
        SetPlayerVirtualWorld(id, GetPlayerVirtualWorld(playerid));
        SetPlayerPos(id, x + 1.5, y, z);

        format(mensaje, sizeof(mensaje), "[Staff] %s te trajo hacia el.", Jugador[playerid][pNombre]);
        SendClientMessage(id, C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Trajiste a %s (ID %d).", Jugador[id][pNombre], id);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/ver", true) || !strcmp(cmd, "/spec", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        if(!strcmp(params, "off", true) || strlen(params) == 0)
        {
            TogglePlayerSpectating(playerid, 0);
            AplicarSkin(playerid);
            SpawnPlayer(playerid);
            SendClientMessage(playerid, C_ADMIN, "[Staff] Dejaste de espectar.");
            return 1;
        }

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /ver [id o nombre] o /ver off");
            return 1;
        }

        new Float:sx, Float:sy, Float:sz, Float:sang;
        GetPlayerPos(playerid, sx, sy, sz);
        GetPlayerFacingAngle(playerid, sang);
        Jugador[playerid][pX] = sx;
        Jugador[playerid][pY] = sy;
        Jugador[playerid][pZ] = sz;
        Jugador[playerid][pAngulo] = sang;
        Jugador[playerid][pInterior] = GetPlayerInterior(playerid);
        Jugador[playerid][pMundo] = GetPlayerVirtualWorld(playerid);

        TogglePlayerSpectating(playerid, 1);
        PlayerSpectatePlayer(playerid, id, SPECTATE_MODE_NORMAL);
        format(mensaje, sizeof(mensaje), "[Staff] Espectando a %s (ID %d). Usa /ver off para salir.", Jugador[id][pNombre], id);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    /* ------------------- sanciones ------------------- */
    if(!strcmp(cmd, "/kick", true) || !strcmp(cmd, "/echar", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        pidx = 0;
        new idTexto[16], razon[96];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        RestoComando(params, pidx, razon, sizeof(razon));

        new id = strval(idTexto);
        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /kick [id] [razon]");
            return 1;
        }
        if(Jugador[id][pAdmin] > Jugador[playerid][pAdmin] && !IsPlayerAdmin(playerid))
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] No puedes expulsar a un administrador de nivel superior.");
            return 1;
        }
        if(strlen(razon) == 0) format(razon, sizeof(razon), "sin motivo");

        format(mensaje, sizeof(mensaje), "[Staff] %s fue expulsado por %s. Motivo: %s",
            Jugador[id][pNombre], Jugador[playerid][pNombre], razon);
        SendClientMessageToAll(C_AVISO, mensaje);

        RegistrarAdmin(Jugador[playerid][pCuenta], "KICK", razon);
        Kick(id);
        return 1;
    }

    if(!strcmp(cmd, "/ban", true) || !strcmp(cmd, "/banear", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        pidx = 0;
        new idTexto[16], horasTexto[16], razon[96];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, horasTexto, sizeof(horasTexto));
        RestoComando(params, pidx, razon, sizeof(razon));

        new id = strval(idTexto);
        new horas = strval(horasTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || horas <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /ban [id] [horas] [razon]");
            return 1;
        }
        if(Jugador[id][pAdmin] > Jugador[playerid][pAdmin] && !IsPlayerAdmin(playerid))
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] No puedes banear a un administrador de nivel superior.");
            return 1;
        }
        if(strlen(razon) == 0) format(razon, sizeof(razon), "sin motivo");

        BanearJugador(playerid, id, razon, horas);
        return 1;
    }

    if(!strcmp(cmd, "/unban", true) || !strcmp(cmd, "/desbanear", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /unban [cuenta]");
            return 1;
        }

        Desbanear(playerid, params);
        return 1;
    }

    if(!strcmp(cmd, "/mute", true) || !strcmp(cmd, "/silenciar", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        pidx = 0;
        new idTexto[16], minTexto[16];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, minTexto, sizeof(minTexto));

        new id = strval(idTexto);
        new minutos = strval(minTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || minutos <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /mute [id] [minutos]");
            return 1;
        }

        Jugador[id][pMuteHasta] = gTick + (minutos * 60);

        format(mensaje, sizeof(mensaje), "[Staff] %s fue silenciado %d minuto(s) por %s.",
            Jugador[id][pNombre], minutos, Jugador[playerid][pNombre]);
        SendClientMessageToAll(C_AVISO, mensaje);
        RegistrarAdmin(Jugador[playerid][pCuenta], "MUTE", Jugador[id][pNombre]);
        return 1;
    }

    if(!strcmp(cmd, "/unmute", true))
    {
        if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /unmute [id o nombre]");
            return 1;
        }

        Jugador[id][pMuteHasta] = 0;
        format(mensaje, sizeof(mensaje), "[Staff] %s ya puede hablar otra vez.", Jugador[id][pNombre]);
        SendClientMessageToAll(C_AVISO, mensaje);
        return 1;
    }

    /* ------------------- ayuda al jugador ------------------- */
    if(!strcmp(cmd, "/curar", true) || !strcmp(cmd, "/heal", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = (strlen(params) == 0) ? playerid : strval(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /curar [id]");
            return 1;
        }

        Jugador[id][pSalud] = 100.0;
        Jugador[id][pChaleco] = 100.0;
        SetPlayerHealth(id, 100.0);
        SetPlayerArmour(id, 100.0);

        format(mensaje, sizeof(mensaje), "[Staff] %s fue curado por un administrador.", Jugador[id][pNombre]);
        SendClientMessage(id, C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Curaste a %s.", Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/armar", true) || !strcmp(cmd, "/givegun", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        pidx = 0;
        new idTexto[16], armaTexto[16], balasTexto[16];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, armaTexto, sizeof(armaTexto));
        LeerParametro(params, pidx, balasTexto, sizeof(balasTexto));

        new id = strval(idTexto);
        new arma = strval(armaTexto);
        new balas = strval(balasTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || arma < 1 || arma > 46 || balas <= 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /armar [id] [arma 1-46] [balas]");
            return 1;
        }

        GivePlayerWeapon(id, arma, balas);
        format(mensaje, sizeof(mensaje), "[Staff] Le diste el arma %d con %d balas a %s.", arma, balas, Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        RegistrarAdmin(Jugador[playerid][pCuenta], "ARMA", Jugador[id][pNombre]);
        return 1;
    }

    if(!strcmp(cmd, "/desarmar", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = (strlen(params) == 0) ? playerid : strval(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /desarmar [id]");
            return 1;
        }

        ResetPlayerWeapons(id);
        format(mensaje, sizeof(mensaje), "[Staff] %s fue desarmado.", Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/congelar", true) || !strcmp(cmd, "/freeze", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /congelar [id o nombre]");
            return 1;
        }

        TogglePlayerControllable(id, 0);
        Jugador[id][pFreezeHasta] = gTick + 3600;
        format(mensaje, sizeof(mensaje), "[Staff] %s fue congelado.", Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        SendClientMessage(id, C_ADMIN, "[Staff] Un administrador te congelo.");
        return 1;
    }

    if(!strcmp(cmd, "/descongelar", true) || !strcmp(cmd, "/unfreeze", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /descongelar [id o nombre]");
            return 1;
        }

        TogglePlayerControllable(id, 1);
        Jugador[id][pFreezeHasta] = 0;
        format(mensaje, sizeof(mensaje), "[Staff] %s fue descongelado.", Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/slap", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = ObtenerObjetivo(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /slap [id o nombre]");
            return 1;
        }

        new Float:x, Float:y, Float:z;
        GetPlayerPos(id, x, y, z);
        SetPlayerPos(id, x, y, z + 1.5);
        SetPlayerVelocity(id, 0.0, 0.0, 0.35);

        format(mensaje, sizeof(mensaje), "[Staff] %s recibio una bofetada de %s.", Jugador[id][pNombre], Jugador[playerid][pNombre]);
        SendClientMessageToAll(C_AVISO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/dardinero", true) || !strcmp(cmd, "/setcash", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;

        pidx = 0;
        new idTexto[16], montoTexto[24];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, montoTexto, sizeof(montoTexto));

        new id = strval(idTexto);
        new monto = strval(montoTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || monto == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /dardinero [id] [monto]");
            return 1;
        }

        if(monto > 0) DarDinero(id, monto); else QuitarDinero(id, -monto);

        FormatearDinero(monto, texto, sizeof(texto));
        format(mensaje, sizeof(mensaje), "[Staff] Le diste %s a %s.", texto, Jugador[id][pNombre]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Un administrador ajusto tu dinero en %s.", texto);
        SendClientMessage(id, C_ADMIN, mensaje);
        RegistrarAdmin(Jugador[playerid][pCuenta], "DINERO", Jugador[id][pNombre]);
        return 1;
    }

    if(!strcmp(cmd, "/skin", true) || !strcmp(cmd, "/setskin", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;

        pidx = 0;
        new idTexto[16], skinTexto[16];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, skinTexto, sizeof(skinTexto));

        new id = strval(idTexto);
        new skin = strval(skinTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || skin < 0 || skin > 311)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /skin [id] [skin 0-311]");
            return 1;
        }

        Jugador[id][pSkin] = skin;
        SetPlayerSkin(id, skin);
        format(mensaje, sizeof(mensaje), "[Staff] Cambiaste el skin de %s a %d.", Jugador[id][pNombre], skin);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/anunciar", true) || !strcmp(cmd, "/aviso", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;
        if(strlen(params) == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /anunciar [mensaje]");
            return 1;
        }

        format(mensaje, sizeof(mensaje), "{FFCC00}[Anuncio] %s", params);
        SendClientMessageToAll(C_AVISO, mensaje);
        format(mensaje, sizeof(mensaje), "~y~Anuncio~n~~w~%s", params);
        GameTextForAll(mensaje, 8000, 4);
        RegistrarAdmin(Jugador[playerid][pCuenta], "ANUNCIO", params);
        return 1;
    }

    if(!strcmp(cmd, "/guardartodos", true) || !strcmp(cmd, "/saveall", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;

        new total = 0;
        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(Jugador[i][pConectado] && Jugador[i][pLogueado])
            {
                GuardarJugador(i, true);
                total++;
            }
        }

        format(mensaje, sizeof(mensaje), "[Staff] Se guardaron los datos de %d jugador(es).", total);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/sethora", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;

        new hora = strval(params);
        if(hora < 0 || hora > 23)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /sethora [0-23]");
            return 1;
        }

        SetWorldTime(hora);
        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(Jugador[i][pLogueado]) SetPlayerTime(i, hora, 0);
        }

        format(mensaje, sizeof(mensaje), "[Staff] %s cambio la hora del servidor a las %d:00.", Jugador[playerid][pNombre], hora);
        SendClientMessageToAll(C_AVISO, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/setclima", true) || !strcmp(cmd, "/clima", true))
    {
        if(!EsAdmin(playerid, NIVEL_ADMIN)) return 0;

        new clima = strval(params);
        if(clima < 0 || clima > 45)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /setclima [0-45]");
            return 1;
        }

        SetWeather(clima);
        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(Jugador[i][pLogueado]) SetPlayerWeather(i, clima);
        }

        format(mensaje, sizeof(mensaje), "[Staff] Clima cambiado a %d.", clima);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/crearveh", true))
    {
        if(!EsAdmin(playerid, NIVEL_JEFE)) return 0;

        new modelo = strval(params);
        if(modelo < 400 || modelo > 611)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /crearveh [modelo 400-611]");
            return 1;
        }

        new Float:x, Float:y, Float:z, Float:ang;
        GetPlayerPos(playerid, x, y, z);
        GetPlayerFacingAngle(playerid, ang);

        new vid = CreateVehicle(modelo, x + 3.0, y, z, ang, 1, 1, -1);
        if(vid == 0 || vid == INVALID_VEHICLE_ID)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] No se pudo crear el vehiculo.");
            return 1;
        }

        format(mensaje, sizeof(mensaje), "[Staff] Vehiculo %d creado (id %d).", modelo, vid);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    if(!strcmp(cmd, "/borrarveh", true))
    {
        if(!EsAdmin(playerid, NIVEL_JEFE)) return 0;

        new vehiculo = GetPlayerVehicleID(playerid);
        if(vehiculo == 0)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Debes estar dentro del vehiculo a borrar.");
            return 1;
        }

        new indice = IndiceVehiculo(vehiculo);
        DestroyVehicle(vehiculo);
        if(indice != -1) LiberarSlotVehiculo(indice);

        SendClientMessage(playerid, C_ADMIN, "[Staff] Vehiculo borrado.");
        return 1;
    }

    if(!strcmp(cmd, "/reparartodos", true))
    {
        if(!EsAdmin(playerid, NIVEL_JEFE)) return 0;

        for(new i = 0; i < MAX_PLAYERS; i++)
        {
            if(!Jugador[i][pLogueado]) continue;
            new vehiculo = GetPlayerVehicleID(i);
            if(vehiculo != 0)
            {
                SetVehicleHealth(vehiculo, 1000.0);
                RepairVehicle(vehiculo);
            }
            Jugador[i][pSalud] = 100.0;
            SetPlayerHealth(i, 100.0);
        }

        SendClientMessageToAll(C_ADMIN, "[Staff] Un administrador reparo todos los vehiculos y curo a los jugadores.");
        return 1;
    }

    if(!strcmp(cmd, "/setadmin", true) || !strcmp(cmd, "/setnivel", true))
    {
        if(!EsAdmin(playerid, NIVEL_DUENO)) return 0;

        pidx = 0;
        new idTexto[16], nivelTexto[16];
        LeerParametro(params, pidx, idTexto, sizeof(idTexto));
        LeerParametro(params, pidx, nivelTexto, sizeof(nivelTexto));

        new id = strval(idTexto);
        new nivel = strval(nivelTexto);

        if(strlen(idTexto) == 0 || id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado] || nivel < 0 || nivel > ADMIN_MAX)
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /setadmin [id] [nivel 0-5]");
            return 1;
        }

        Jugador[id][pAdmin] = nivel;

        new query[192];
        mysql_format(DB, query, sizeof(query),
            "UPDATE `jugadores` SET `nivel_admin`=%d WHERE `id`=%d", nivel, Jugador[id][pID]);
        mysql_pquery(DB, query, "", "");

        new nivelNombre[24];
        format(nivelNombre, sizeof(nivelNombre), "%s", gNivelAdmin[nivel]);

        format(mensaje, sizeof(mensaje), "[Staff] %s ahora es %s (nivel %d).", Jugador[id][pNombre], nivelNombre, nivel);
        SendClientMessageToAll(C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Tu nivel de administracion ahora es %d (%s).", nivel, nivelNombre);
        SendClientMessage(id, C_ADMIN, mensaje);
        RegistrarAdmin(Jugador[playerid][pCuenta], "SETADMIN", Jugador[id][pNombre]);
        return 1;
    }

    if(!strcmp(cmd, "/verstats", true) || !strcmp(cmd, "/chequear", true))
    {
        if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 0;

        new id = (strlen(params) == 0) ? playerid : strval(params);
        if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
        {
            SendClientMessage(playerid, C_ERROR, "[Staff] Uso: /verstats [id]");
            return 1;
        }

        new dinero[32], banco[32], tiempo[32];
        FormatearDinero(Jugador[id][pDinero], dinero, sizeof(dinero));
        FormatearDinero(Jugador[id][pBanco], banco, sizeof(banco));
        TiempoTexto(Jugador[id][pTiempo], tiempo, sizeof(tiempo));

        format(mensaje, sizeof(mensaje), "[Staff] %s (ID %d) cuenta #%d admin %d",
            Jugador[id][pNombre], id, Jugador[id][pID], Jugador[id][pAdmin]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Dinero %s | Banco %s | Puntaje %d | Muertes %d | Asesinatos %d",
            dinero, banco, Jugador[id][pPuntaje], Jugador[id][pMuertes], Jugador[id][pAsesinatos]);
        SendClientMessage(playerid, C_ADMIN, mensaje);
        format(mensaje, sizeof(mensaje), "[Staff] Trabajo %d nivel %d | Vehiculos %d | Tiempo %s | Ping %d",
            Jugador[id][pTrabajo], Jugador[id][pTrabajoNivel], ContarVehiculosJugador(id), tiempo, GetPlayerPing(id));
        SendClientMessage(playerid, C_ADMIN, mensaje);
        return 1;
    }

    return 0;
}

NivelAdminNombreCorto(nivel, dest[], longitud)
{
    if(nivel < 0) nivel = 0;
    if(nivel > ADMIN_MAX) nivel = ADMIN_MAX;
    format(dest, longitud, "%s", gNivelAdmin[nivel]);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Baneos
 * ------------------------------------------------------------------------ */

BanearJugador(adminid, jugadorid, const razon[], horas)
{
    new ip[24];
    GetPlayerIp(jugadorid, ip, sizeof(ip));

    new query[512];
    mysql_format(DB, query, sizeof(query),
        "INSERT INTO `baneos` (`usuario`,`ip`,`admin`,`razon`,`expira`) VALUES ('%e','%e','%e','%e', DATE_ADD(NOW(), INTERVAL %d HOUR))",
        Jugador[jugadorid][pNombre], ip, Jugador[adminid][pNombre], razon, horas);
    mysql_pquery(DB, query, "", "");

    /* marcar la cuenta como baneada */
    mysql_format(DB, query, sizeof(query),
        "UPDATE `jugadores` SET `baneado`=1 WHERE `usuario`='%e'", Jugador[jugadorid][pNombre]);
    mysql_pquery(DB, query, "", "");

    new mensaje[192];
    format(mensaje, sizeof(mensaje), "[Staff] %s fue baneado %d hora(s) por %s. Motivo: %s",
        Jugador[jugadorid][pNombre], horas, Jugador[adminid][pNombre], razon);
    SendClientMessageToAll(C_AVISO, mensaje);

    format(mensaje, sizeof(mensaje), "[XatuRP] Fuiste baneado %d hora(s). Motivo: %s", horas, razon);
    SendClientMessage(jugadorid, C_ERROR, mensaje);

    RegistrarAdmin(Jugador[adminid][pCuenta], "BAN", razon);
    Kick(jugadorid);
    return 1;
}

Desbanear(adminid, const cuenta[])
{
    new query[256];
    mysql_format(DB, query, sizeof(query),
        "DELETE FROM `baneos` WHERE `usuario`='%e'", cuenta);
    mysql_tquery(DB, query, "CB_Desbanear", "iis", adminid, Jugador[adminid][pToken], cuenta);

    mysql_format(DB, query, sizeof(query),
        "UPDATE `jugadores` SET `baneado`=0 WHERE `usuario`='%e'", cuenta);
    mysql_pquery(DB, query, "", "");
    return 1;
}

public CB_Desbanear(adminid, token, const cuenta[])
{
    if(!TokenValido(adminid, token)) return 1;

    new mensaje[160];
    if(cache_affected_rows() > 0)
        format(mensaje, sizeof(mensaje), "[Staff] La cuenta %s fue desbaneada.", cuenta);
    else
        format(mensaje, sizeof(mensaje), "[Staff] No se encontro ningun baneo activo para %s.", cuenta);

    SendClientMessage(adminid, C_ADMIN, mensaje);
    RegistrarAdmin(Jugador[adminid][pCuenta], "UNBAN", cuenta);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Dialogo de administracion por jugador
 * ------------------------------------------------------------------------ */

MostrarDialogoAdmin(playerid)
{
    new lista[1024];
    JugadoresOnline(lista, sizeof(lista));

    ShowPlayerDialog(playerid, DLG_ADMIN, DIALOG_STYLE_LIST,
        "{FFCC00}Panel de administracion - jugadores", lista, "Elegir", "Cerrar");
    return 1;
}

/* --------------------------------------------------------------------------
 *  DIALOGOS DE JUEGO
 * ------------------------------------------------------------------------ */

DialogosDeJuego(playerid, dialogid, response, listitem, inputtext[])
{
    if(!Jugador[playerid][pLogueado]) return 1;

    new mensaje[384];

    switch(dialogid)
    {
        /* ---------------- trabajos ---------------- */
        case DLG_TRABAJOS:
        {
            if(!response) return 1;
            if(listitem < 0 || listitem >= MAX_TRABAJOS) return 1;

            Jugador[playerid][pTrabajoSeleccionado] = listitem;

            new nombre[32];
            NombreModelo(Trabajo[listitem][trVehiculo], nombre, sizeof(nombre));

            format(mensaje, sizeof(mensaje),
                "{FFCC00}%s{FFFFFF}\n\n%s\n\n{FFFFFF}Pago base: $%d por entrega\nVehiculo de trabajo: %s\nTu nivel actual: %d\n\n{AAAAAA}Al aceptar seras llevado al deposito y recibiras el vehiculo.",
                Trabajo[listitem][trNombre], Trabajo[listitem][trDesc],
                Trabajo[listitem][trPago], nombre, Jugador[playerid][pTrabajoNivel]);

            ShowPlayerDialog(playerid, DLG_TRABAJO_CONFIRM, DIALOG_STYLE_MSGBOX,
                "{FFCC00}Confirmar trabajo", mensaje, "Empezar", "Cancelar");
        }

        case DLG_TRABAJO_CONFIRM:
        {
            if(!response) return 1;
            DarTrabajo(playerid, Jugador[playerid][pTrabajoSeleccionado]);
        }

        /* ---------------- banco ---------------- */
        case DLG_BANCO:
        {
            if(!response) return 1;

            new dinero[32], banco[32];
            FormatearDinero(Jugador[playerid][pDinero], dinero, sizeof(dinero));
            FormatearDinero(Jugador[playerid][pBanco], banco, sizeof(banco));

            switch(listitem)
            {
                case 0:
                {
                    format(mensaje, sizeof(mensaje),
                        "{FFCC00}Estado de tu cuenta{FFFFFF}\n\nEfectivo: %s\nBanco: %s\nInteres por cheque: %d%%\n\n{AAAAAA}El interes se paga junto con el sueldo cada %d minutos.",
                        dinero, banco, INTERES_BANCO, TIEMPO_SUELDO / 60);
                    new tituloBanco[64];
                    format(tituloBanco, sizeof(tituloBanco), "{FFCC00}Banco %s", NOMBRE_SERVIDOR);
                    ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX,
                        tituloBanco, mensaje, "Cerrar", "");
                }
                case 1:
                {
                    Jugador[playerid][pAccionBanco] = 1;
                    format(mensaje, sizeof(mensaje), "{FFFFFF}Cuanto quieres depositar?\n\n{AAAAAA}Efectivo disponible: %s", dinero);
                    ShowPlayerDialog(playerid, DLG_BANCO_MONTO, DIALOG_STYLE_INPUT,
                        "{FFCC00}Depositar", mensaje, "Depositar", "Cancelar");
                }
                case 2:
                {
                    Jugador[playerid][pAccionBanco] = 2;
                    format(mensaje, sizeof(mensaje), "{FFFFFF}Cuanto quieres retirar?\n\n{AAAAAA}Saldo en el banco: %s", banco);
                    ShowPlayerDialog(playerid, DLG_BANCO_MONTO, DIALOG_STYLE_INPUT,
                        "{FFCC00}Retirar", mensaje, "Retirar", "Cancelar");
                }
            }
        }

        case DLG_BANCO_MONTO:
        {
            if(!response) return 1;

            new monto = strval(inputtext);
            if(monto <= 0)
            {
                SendClientMessage(playerid, C_ERROR, "[Banco] Cantidad invalida.");
                return 1;
            }

            new texto[32];

            if(Jugador[playerid][pAccionBanco] == 1)
            {
                if(monto > Jugador[playerid][pDinero])
                {
                    SendClientMessage(playerid, C_ERROR, "[Banco] No tienes tanto efectivo.");
                    return 1;
                }
                QuitarDinero(playerid, monto);
                Jugador[playerid][pBanco] += monto;
                FormatearDinero(monto, texto, sizeof(texto));
                format(mensaje, sizeof(mensaje), "[Banco] Depositaste %s. Saldo: %s", texto,
                    FormatearDinero(Jugador[playerid][pBanco], texto, sizeof(texto)));
                SendClientMessage(playerid, C_DINERO, mensaje);
            }
            else
            {
                if(monto > Jugador[playerid][pBanco])
                {
                    SendClientMessage(playerid, C_ERROR, "[Banco] No tienes tanto dinero en el banco.");
                    return 1;
                }
                Jugador[playerid][pBanco] -= monto;
                DarDinero(playerid, monto);
                FormatearDinero(monto, texto, sizeof(texto));
                format(mensaje, sizeof(mensaje), "[Banco] Retiraste %s. Saldo: %s", texto,
                    FormatearDinero(Jugador[playerid][pBanco], texto, sizeof(texto)));
                SendClientMessage(playerid, C_DINERO, mensaje);
            }
        }

        /* ---------------- concesionario ---------------- */
        case DLG_CATALOGO:
        {
            if(!response) return 1;
            if(listitem < 0 || listitem >= MAX_CATALOGO) return 1;

            Jugador[playerid][pCatalogoSeleccionado] = listitem;

            new precio[32], efectivo[32];
            FormatearDinero(Jugador[playerid][pDinero], efectivo, sizeof(efectivo));
            format(mensaje, sizeof(mensaje),
                "{FFCC00}%s{FFFFFF}\n\nPrecio: %s\nTu efectivo: %s\nLicencia: %s\n\n{AAAAAA}El vehiculo aparecera en la salida del concesionario con una placa nueva.",
                gCatNombre[listitem], precio, efectivo,
                Jugador[playerid][pLicencia] ? "si" : "NO (necesitas /comprarlicencia)");

            ShowPlayerDialog(playerid, DLG_COMPRA_CONFIRM, DIALOG_STYLE_MSGBOX,
                "{FFCC00}Confirmar compra", mensaje, "Comprar", "Cancelar");
        }

        case DLG_COMPRA_CONFIRM:
        {
            if(!response) return 1;
            ComprarVehiculo(playerid, Jugador[playerid][pCatalogoSeleccionado]);
        }

        case DLG_PRUEBA:
        {
            if(!response) return 1;
            ProbarVehiculo(playerid, listitem);
        }

        /* ---------------- vehiculos propios ---------------- */
        case DLG_VEHICULOS:
        {
            if(!response) return 1;

            new slot = SlotVehiculoPorNumero(playerid, listitem + 1);
            if(slot == -1) return 1;

            Jugador[playerid][pVehSeleccionado] = slot;
            MostrarInfoVehiculo(playerid, slot);
        }

        /* ---------------- ayuda ---------------- */
        case DLG_AYUDA:
        {
            if(!response) return 1;

            switch(listitem)
            {
                case 0: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Informacion basica{FFFFFF}\n\n/ayuda - esta lista\n/id - tu ID y cuenta\n/hora - fecha y hora\n/tiempo - tiempo jugado\n/stats - tus estadisticas\n/jugadores - conectados\n/admines - staff online\n/salir - guardar y salir");
                case 1: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Dinero y banco{FFFFFF}\n\n/dinero - efectivo y banco\n/banco - menu del banco\n/depositar [monto]\n/retirar [monto]\n/pagar [id] [monto]\n\nEl sueldo se paga cada %d minutos mas el interes del banco.", TIEMPO_SUELDO / 60);
                case 2: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Trabajos{FFFFFF}\n\n/trabajos - elegir trabajo\n/dejartrabajo - renunciar\n/carga - estado del turno\n/asistencia - pedir mecanico (en vehiculo)\n/asistencias - ver pedidos\n/reparar - reparar (mecanicos)\n\nTrabajos: Taxista, Camionero, Basurero, Mecanico, Repartidor y Minero.");
                case 3: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Concesionario y vehiculos{FFFFFF}\n\n/comprarlicencia - licencia ($5.000)\n/comprar - catalogo de vehiculos\n/probar - prueba de manejo\n/devolver - devolver la prueba\n/vehiculos - tus vehiculos\n/estacionar - guardar posicion\n/cerrar y /abrir - bloquear\n/motor /luces /capot /puertas /baul\n/vender [numero]");
                case 4: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Rol y comunicacion{FFFFFF}\n\nChat normal - habla cerca (20 metros)\n/me [accion] - accion de tu personaje\n/do [descripcion] - descripcion del entorno\n/b [texto] - fuera de rol local\n/s [texto] - gritar (35 metros)\n/reportar [id] [motivo]");
                case 5: format(mensaje, sizeof(mensaje),
                    "{FFCC00}Reportes y staff{FFFFFF}\n\n/reportar [id] [motivo] - reportar a un jugador\n\nSi eres staff:\n/acmds - comandos de administracion\n/a [mensaje] - chat de administracion\n/reportes - reportes pendientes\n/admin - panel de jugadores");
                default: return 1;
            }

            ShowPlayerDialog(playerid, DLG_AYUDA_CAT, DIALOG_STYLE_MSGBOX,
                "{FFCC00}Ayuda " NOMBRE_SERVIDOR, mensaje, "Cerrar", "");
        }

        case DLG_AYUDA_CAT: return 1;

        /* ---------------- panel de administracion ---------------- */
        case DLG_ADMIN:
        {
            if(!response) return 1;
            if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 1;

            new id = JugadorIDPorFila(listitem);
            if(id == INVALID_PLAYER_ID)
            {
                SendClientMessage(playerid, C_ERROR, "[Staff] Ese jugador ya no esta conectado.");
                return 1;
            }

            Jugador[playerid][pAdminSeleccionado] = id;

            format(mensaje, sizeof(mensaje),
                "{FFFFFF}Ir al jugador\nTraer al jugador\nEspectar\nCurar\nDar $10.000\nSilenciar 10 minutos\nExpulsar\nBanear 24 horas\nVer estadisticas");

            new titulo[96];
            format(titulo, sizeof(titulo), "{FFCC00}Acciones sobre %s (ID %d)", Jugador[id][pNombre], id);

            ShowPlayerDialog(playerid, DLG_ADMIN_ACCION, DIALOG_STYLE_LIST, titulo, mensaje, "Elegir", "Cancelar");
        }

        case DLG_ADMIN_ACCION:
        {
            if(!response) return 1;
            if(!EsAdmin(playerid, NIVEL_AYUDANTE)) return 1;

            new id = Jugador[playerid][pAdminSeleccionado];
            if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado])
            {
                SendClientMessage(playerid, C_ERROR, "[Staff] Ese jugador ya no esta conectado.");
                return 1;
            }

            switch(listitem)
            {
                case 0:
                {
                    new Float:x, Float:y, Float:z;
                    GetPlayerPos(id, x, y, z);
                    SetPlayerPos(playerid, x + 1.5, y, z);
                    SendClientMessage(playerid, C_ADMIN, "[Staff] Fuiste hacia el jugador.");
                }
                case 1:
                {
                    new Float:x, Float:y, Float:z;
                    GetPlayerPos(playerid, x, y, z);
                    SetPlayerPos(id, x + 1.5, y, z);
                    SendClientMessage(playerid, C_ADMIN, "[Staff] Trajiste al jugador.");
                }
                case 2:
                {
                    TogglePlayerSpectating(playerid, 1);
                    PlayerSpectatePlayer(playerid, id, SPECTATE_MODE_NORMAL);
                    SendClientMessage(playerid, C_ADMIN, "[Staff] Espectando. Usa /ver off para salir.");
                }
                case 3:
                {
                    if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 1;
                    Jugador[id][pSalud] = 100.0;
                    Jugador[id][pChaleco] = 100.0;
                    SetPlayerHealth(id, 100.0);
                    SetPlayerArmour(id, 100.0);
                    SendClientMessage(playerid, C_ADMIN, "[Staff] Jugador curado.");
                }
                case 4:
                {
                    if(!EsAdmin(playerid, NIVEL_ADMIN)) return 1;
                    DarDinero(id, 10000);
                    SendClientMessage(playerid, C_ADMIN, "[Staff] Le diste $10.000 al jugador.");
                    format(mensaje, sizeof(mensaje), "[Staff] Un administrador te dio $10.000.");
                    SendClientMessage(id, C_ADMIN, mensaje);
                }
                case 5:
                {
                    Jugador[id][pMuteHasta] = gTick + 600;
                    format(mensaje, sizeof(mensaje), "[Staff] %s fue silenciado 10 minutos.", Jugador[id][pNombre]);
                    SendClientMessageToAll(C_AVISO, mensaje);
                }
                case 6:
                {
                    format(mensaje, sizeof(mensaje), "[Staff] %s fue expulsado por %s.", Jugador[id][pNombre], Jugador[playerid][pNombre]);
                    SendClientMessageToAll(C_AVISO, mensaje);
                    RegistrarAdmin(Jugador[playerid][pCuenta], "KICK", Jugador[id][pNombre]);
                    Kick(id);
                }
                case 7:
                {
                    if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 1;
                    format(mensaje, sizeof(mensaje), "{FFFFFF}Escribe las horas y el motivo.\n\n{AAAAAA}Ejemplo: 24 Uso de trucos");
                    ShowPlayerDialog(playerid, DLG_BAN, DIALOG_STYLE_INPUT,
                        "{FFCC00}Banear jugador", mensaje, "Banear", "Cancelar");
                }
                case 8:
                {
                    new dinero[32], banco[32];
                    FormatearDinero(Jugador[id][pDinero], dinero, sizeof(dinero));
                    FormatearDinero(Jugador[id][pBanco], banco, sizeof(banco));
                    format(mensaje, sizeof(mensaje),
                        "{FFCC00}%s (ID %d){FFFFFF}\n\nCuenta #%d\nAdmin: %d\nEfectivo: %s\nBanco: %s\nPuntaje: %d\nMuertes: %d\nAsesinatos: %d\nTrabajo: %d (nivel %d)\nVehiculos: %d\nPing: %d",
                        Jugador[id][pNombre], id, Jugador[id][pID], Jugador[id][pAdmin],
                        dinero, banco, Jugador[id][pPuntaje], Jugador[id][pMuertes],
                        Jugador[id][pAsesinatos], Jugador[id][pTrabajo], Jugador[id][pTrabajoNivel],
                        ContarVehiculosJugador(id), GetPlayerPing(id));
                    ShowPlayerDialog(playerid, DLG_JUGADORES, DIALOG_STYLE_MSGBOX,
                        "{FFCC00}Estadisticas del jugador", mensaje, "Cerrar", "");
                }
            }
        }

        case DLG_BAN:
        {
            if(!response) return 1;
            if(!EsAdmin(playerid, NIVEL_MODERADOR)) return 1;

            new id = Jugador[playerid][pAdminSeleccionado];
            if(id < 0 || id >= MAX_PLAYERS || !Jugador[id][pLogueado]) return 1;

            new pidx = 0, horasTexto[16], razon[96];
            new entrada[128];
            format(entrada, sizeof(entrada), "%s", inputtext);

            LeerParametro(entrada, pidx, horasTexto, sizeof(horasTexto));
            RestoComando(entrada, pidx, razon, sizeof(razon));

            new horas = strval(horasTexto);
            if(horas <= 0) horas = 24;
            if(strlen(razon) == 0) format(razon, sizeof(razon), "sin motivo");

            BanearJugador(playerid, id, razon, horas);
        }

        case DLG_REPORTE:
        {
            if(!response) return 1;

            new contador = -1;
            for(new i = 0; i < MAX_PLAYERS; i++)
            {
                if(Reporte[i][rpActiva] == 0) continue;
                contador++;
                if(contador == listitem)
                {
                    format(mensaje, sizeof(mensaje), "[Staff] Reporte de %s contra %s marcado como atendido.",
                        Reporte[i][rpDeNombre], Reporte[i][rpContraNombre]);
                    SendClientMessage(playerid, C_ADMIN, mensaje);
                    Reporte[i][rpActiva] = 0;
                    break;
                }
            }
        }

        case DLG_JUGADORES: return 1;
    }

    return 1;
}

MostrarDialogoBanco(playerid)
{
    new dinero[32], banco[32], info[256];
    FormatearDinero(Jugador[playerid][pDinero], dinero, sizeof(dinero));
    FormatearDinero(Jugador[playerid][pBanco], banco, sizeof(banco));

    format(info, sizeof(info), "{FFCC00}Banco %s{FFFFFF}\n\nEfectivo: %s\nBanco: %s\n\n{AAAAAA}Elige una opcion.", NOMBRE_SERVIDOR, dinero, banco);

    ShowPlayerDialog(playerid, DLG_BANCO, DIALOG_STYLE_LIST, "{FFCC00}Banco",
        "{FFFFFF}Ver estado de la cuenta\nDepositar dinero\nRetirar dinero", "Aceptar", "Salir");

    SendClientMessage(playerid, C_DINERO, info);
    return 1;
}

MostrarDialogoReportes(playerid)
{
    new lista[1024], fila[192], cantidad = 0;

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(Reporte[i][rpActiva] == 0) continue;
        format(fila, sizeof(fila), "%s (ID %d) contra %s (ID %d): %s\n",
            Reporte[i][rpDeNombre], Reporte[i][rpDe],
            Reporte[i][rpContraNombre], Reporte[i][rpContra], Reporte[i][rpRazon]);
        strcat(lista, fila, sizeof(lista));
        cantidad++;
    }

    if(cantidad == 0)
    {
        SendClientMessage(playerid, C_INFO, "[Staff] No hay reportes pendientes.");
        return 1;
    }

    ShowPlayerDialog(playerid, DLG_REPORTE, DIALOG_STYLE_LIST,
        "{FFCC00}Reportes pendientes", lista, "Marcar atendido", "Cerrar");
    return 1;
}

/* Devuelve el playerid que ocupa la fila N de la lista de jugadores online */
JugadorIDPorFila(fila)
{
    new contador = 0;
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(!Jugador[i][pConectado] || !Jugador[i][pLogueado]) continue;
        if(contador == fila) return i;
        contador++;
    }
    return INVALID_PLAYER_ID;
}
/* --------------------------------------------------------------------------
 *  Resuelve "id" o "nombre" a un ID de jugador valido.
 *  Devuelve INVALID_PLAYER_ID si no se encuentra a nadie.
 * ------------------------------------------------------------------------ */

ObtenerObjetivo(const texto[])
{
    if(strlen(texto) == 0) return INVALID_PLAYER_ID;

    new id = strval(texto);
    if(id > 0) return id;

    return ObtenerIDPorNombre(texto);
}


/* ==========================================================================
 *  08. UTILIDADES: CADENAS, FORMATO, SEGURIDAD Y SHA-256
 * ========================================================================== */

/* --------------------------------------------------------------------------
 *  Tokens de conexion (evitan actuar sobre un slot reutilizado)
 * ------------------------------------------------------------------------ */

TokenValido(playerid, token)
{
    if(playerid < 0 || playerid >= MAX_PLAYERS) return 0;
    if(!Jugador[playerid][pConectado]) return 0;
    if(Jugador[playerid][pToken] != token) return 0;
    if(!IsPlayerConnected(playerid)) return 0;
    return 1;
}

/* --------------------------------------------------------------------------
 *  Manejo de cadenas y parametros
 * ------------------------------------------------------------------------ */

ExtraerComando(const texto[], &indice)
{
    new resultado[32];
    new longitud = strlen(texto);

    while((indice < longitud) && (texto[indice] <= ' ')) indice++;

    new inicio = indice;
    while((indice < longitud) && (texto[indice] > ' ') && ((indice - inicio) < (sizeof(resultado) - 1)))
    {
        resultado[indice - inicio] = texto[indice];
        indice++;
    }
    resultado[indice - inicio] = EOS;
    return resultado;
}

RestoComando(const texto[], indice, dest[], longitud)
{
    new total = strlen(texto);
    new i = 0;

    while(indice < total && texto[indice] <= ' ') indice++;

    while(indice < total && i < longitud - 1)
    {
        dest[i++] = texto[indice++];
    }
    dest[i] = EOS;

    while(i > 0 && dest[i - 1] <= ' ')
    {
        i--;
        dest[i] = EOS;
    }
    return i;
}

LeerParametro(const texto[], &indice, dest[], longitud)
{
    dest[0] = EOS;
    new total = strlen(texto);

    while(indice < total && texto[indice] <= ' ') indice++;

    new i = 0;
    while(indice < total && texto[indice] > ' ' && i < longitud - 1)
    {
        dest[i++] = texto[indice++];
    }
    dest[i] = EOS;
    return i;
}

/* --------------------------------------------------------------------------
 *  Validaciones
 * ------------------------------------------------------------------------ */

CaracterPermitido(caracter)
{
    if(caracter >= 'a' && caracter <= 'z') return 1;
    if(caracter >= 'A' && caracter <= 'Z') return 1;
    if(caracter >= '0' && caracter <= '9') return 1;
    if(caracter == '_' || caracter == '.' || caracter == '[' || caracter == ']' ||
       caracter == '=' || caracter == '@' || caracter == '-') return 1;
    return 0;
}

NombreSeguro(const nombre[])
{
    new longitud = strlen(nombre);
    if(longitud < 3 || longitud > 24) return 0;

    for(new i = 0; i < longitud; i++)
    {
        if(!CaracterPermitido(nombre[i])) return 0;
    }
    return 1;
}

CuentaValida(const cuenta[])
{
    new longitud = strlen(cuenta);
    if(longitud < 3 || longitud > 24) return 0;

    for(new i = 0; i < longitud; i++)
    {
        if(!CaracterPermitido(cuenta[i])) return 0;
    }
    return 1;
}

/* --------------------------------------------------------------------------
 *  Formato
 * ------------------------------------------------------------------------ */

FormatearDinero(cantidad, dest[], longitud)
{
    new negativo = (cantidad < 0);
    new valor = negativo ? -cantidad : cantidad;

    new invertido[32];
    new pos = 0;
    new digitos = 0;

    do
    {
        if(digitos > 0 && (digitos % 3) == 0 && pos < 28) invertido[pos++] = '.';
        if(pos < 28) invertido[pos++] = '0' + (valor % 10);
        valor /= 10;
        digitos++;
    }
    while(valor > 0 && pos < 28);

    invertido[pos] = EOS;

    new salida[40];
    new j = 0;

    if(negativo) salida[j++] = '-';
    salida[j++] = '$';

    for(new i = pos - 1; i >= 0 && j < 38; i--) salida[j++] = invertido[i];
    salida[j] = EOS;

    format(dest, longitud, "%s", salida);
    return 1;
}

TiempoTexto(segundos, dest[], longitud)
{
    if(segundos < 0) segundos = 0;

    new dias = segundos / 86400;
    new horas = (segundos % 86400) / 3600;
    new minutos = (segundos % 3600) / 60;

    if(dias > 0)          format(dest, longitud, "%dd %dh %dm", dias, horas, minutos);
    else if(horas > 0)    format(dest, longitud, "%dh %dm", horas, minutos);
    else                  format(dest, longitud, "%dm %ds", minutos, segundos % 60);

    return 1;
}

/* --------------------------------------------------------------------------
 *  Distancias
 * ------------------------------------------------------------------------ */

Float:DistanciaPuntos(Float:ax, Float:ay, Float:az, Float:bx, Float:by, Float:bz)
{
    new Float:dx = ax - bx;
    new Float:dy = ay - by;
    new Float:dz = az - bz;

    return floatsqroot((dx * dx) + (dy * dy) + (dz * dz));
}

ColorAleatorio()
{
    new rojo   = random(190) + 60;
    new verde  = random(190) + 60;
    new azul   = random(190) + 60;

    return (rojo << 16) | (verde << 8) | azul | 0xFF;
}

/* ==========================================================================
 *  SHA-256 (FIPS 180-4) implementado en Pawn puro
 *  ------------------------------------------------------------------------
 *  Se usa para guardar las contrasenias de forma segura:
 *      hash = SHA256( contrasenia + salt )
 *  El salt es aleatorio y unico para cada cuenta.
 * ========================================================================== */

#define SHA_ROTR(%1,%2) (((%1) >>> (%2)) | ((%1) << (32 - (%2))))

new gSHA_H[8];
new gSHA_bytes;
new gSHA_buf[64];
new gSHA_buflen;

new const gSHA_K[64] =
{
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
};

SHA256_Inicio()
{
    gSHA_H[0] = 0x6a09e667;
    gSHA_H[1] = 0xbb67ae85;
    gSHA_H[2] = 0x3c6ef372;
    gSHA_H[3] = 0xa54ff53a;
    gSHA_H[4] = 0x510e527f;
    gSHA_H[5] = 0x9b05688c;
    gSHA_H[6] = 0x1f83d9ab;
    gSHA_H[7] = 0x5be0cd19;
    gSHA_bytes  = 0;
    gSHA_buflen = 0;
    return 1;
}

SHA256_Actualizar(const datos[], longitud)
{
    for(new i = 0; i < longitud; i++)
    {
        gSHA_buf[gSHA_buflen++] = datos[i] & 0xFF;

        if(gSHA_buflen == 64)
        {
            SHA256_Bloque(gSHA_buf);
            gSHA_buflen = 0;
        }
    }

    gSHA_bytes += longitud;
    return 1;
}

SHA256_Final(dest[])
{
    new bits = gSHA_bytes * 8;

    gSHA_buf[gSHA_buflen++] = 0x80;

    if(gSHA_buflen > 56)
    {
        while(gSHA_buflen < 64)
        {
            gSHA_buf[gSHA_buflen] = 0;
            gSHA_buflen++;
        }
        SHA256_Bloque(gSHA_buf);
        gSHA_buflen = 0;
    }

    while(gSHA_buflen < 56)
    {
        gSHA_buf[gSHA_buflen] = 0;
        gSHA_buflen++;
    }

    gSHA_buf[56] = 0;
    gSHA_buf[57] = 0;
    gSHA_buf[58] = 0;
    gSHA_buf[59] = 0;
    gSHA_buf[60] = (bits >>> 24) & 0xFF;
    gSHA_buf[61] = (bits >>> 16) & 0xFF;
    gSHA_buf[62] = (bits >>> 8) & 0xFF;
    gSHA_buf[63] = bits & 0xFF;
    SHA256_Bloque(gSHA_buf);

    new const hex[] = "0123456789abcdef";

    for(new i = 0; i < 8; i++)
    {
        for(new j = 0; j < 4; j++)
        {
            new byte = (gSHA_H[i] >>> (24 - (j * 8))) & 0xFF;
            dest[(i * 8) + (j * 2)]     = hex[byte >>> 4];
            dest[(i * 8) + (j * 2) + 1] = hex[byte & 0x0F];
        }
    }
    dest[64] = EOS;
    return 1;
}

SHA256_Bloque(const bloque[])
{
    new w[64];

    for(new i = 0; i < 16; i++)
    {
        w[i] = (bloque[i * 4] << 24) | (bloque[i * 4 + 1] << 16) |
               (bloque[i * 4 + 2] << 8) | bloque[i * 4 + 3];
    }

    for(new i = 16; i < 64; i++)
    {
        new x = w[i - 15];
        new y = w[i - 2];
        new s0 = SHA_ROTR(x, 7) ^ SHA_ROTR(x, 18) ^ (x >>> 3);
        new s1 = SHA_ROTR(y, 17) ^ SHA_ROTR(y, 19) ^ (y >>> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }

    new a = gSHA_H[0];
    new b = gSHA_H[1];
    new c = gSHA_H[2];
    new d = gSHA_H[3];
    new e = gSHA_H[4];
    new f = gSHA_H[5];
    new g = gSHA_H[6];
    new h = gSHA_H[7];

    for(new i = 0; i < 64; i++)
    {
        new S1  = SHA_ROTR(e, 6) ^ SHA_ROTR(e, 11) ^ SHA_ROTR(e, 25);
        new ch  = (e & f) ^ ((~e) & g);
        new t1  = h + S1 + ch + gSHA_K[i] + w[i];
        new S0  = SHA_ROTR(a, 2) ^ SHA_ROTR(a, 13) ^ SHA_ROTR(a, 22);
        new maj = (a & b) ^ (a & c) ^ (b & c);
        new t2  = S0 + maj;

        h = g;
        g = f;
        f = e;
        e = d + t1;
        d = c;
        c = b;
        b = a;
        a = t1 + t2;
    }

    gSHA_H[0] += a;
    gSHA_H[1] += b;
    gSHA_H[2] += c;
    gSHA_H[3] += d;
    gSHA_H[4] += e;
    gSHA_H[5] += f;
    gSHA_H[6] += g;
    gSHA_H[7] += h;
    return 1;
}

SHA256_Hex(const datos[], longitud, dest[])
{
    SHA256_Inicio();
    SHA256_Actualizar(datos, longitud);
    SHA256_Final(dest);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Contrasenias
 * ------------------------------------------------------------------------ */

GenerarSalt(dest[], longitud)
{
    new const caracteres[] = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    new cantidad = sizeof(caracteres) - 1;
    new i;

    for(i = 0; i < longitud - 1 && i < 16; i++) dest[i] = caracteres[random(cantidad)];
    dest[i] = EOS;
    return 1;
}

HashClave(const clave[], const salt[], dest[])
{
    new buffer[160];
    buffer[0] = EOS;

    strcat(buffer, clave, sizeof(buffer));
    strcat(buffer, salt, sizeof(buffer));

    SHA256_Hex(buffer, strlen(buffer), dest);
    return 1;
}

/* --------------------------------------------------------------------------
 *  Fecha y hora con formato para MySQL (AAAA-MM-DD HH:MM:SS)
 * ------------------------------------------------------------------------ */

FechaHoraActual(dest[], longitud)
{
    new hora, minuto, segundo, dia, mes, anio;
    gettime(hora, minuto, segundo);
    getdate(anio, mes, dia);
    format(dest, longitud, "%04d-%02d-%02d %02d:%02d:%02d", anio, mes, dia, hora, minuto, segundo);
    return 1;
}
