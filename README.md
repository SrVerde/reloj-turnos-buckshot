# Reloj de Turnos — mod para Buckshot Roulette (multijugador)

Reloj de ajedrez para los turnos del multijugador de **Buckshot Roulette** (Steam v2.2.0.6).

- Cada jugador tiene una **bolsa de tiempo por ronda** (por defecto 30 s) y gana **+2 s** al terminar cada turno.
- El reloj solo corre cuando tienes el control: se para en disparos, animaciones, recarga y reparto, y hay 0,5 s de gracia al recuperar el control.
- Sin bolsa entras en **prórroga** (5 s por turno). Si la agotas, **pierdes una vida** y pasa el turno.
- Pantalla propia con el estilo de terminal del juego, **en amarillo APG** para distinguir lo del mod: se abre desde la fila amarilla **RELOJ DE TURNOS** del lobby, desde el menu de pausa de la partida o con F8. Modos Relámpago / Recomendado / Holgado, **preset competitivo** para la sala, puntero visible y más.
- **Todos los jugadores de la sala necesitan el mod.** Con el mod solo puedes entrar en salas de gente que también lo tenga.

## Instalar

1. Descarga el mod: **[RelojTurnos (zip)](https://github.com/SrVerde/reloj-turnos-buckshot/archive/refs/heads/main.zip)** y extráelo.
2. En Steam: clic derecho en Buckshot Roulette → **Administrar** → **Ver archivos locales** → entra en `Buckshot Roulette_windows`.
3. Copia ahí la carpeta **RelojTurnos** (está dentro del zip), junto a `Buckshot Roulette.exe`.
4. Doble clic en `RelojTurnos\instalar.bat`.
5. Abre el juego.

Para quitarlo: `RelojTurnos\desinstalar.bat`. Más detalles en [`RelojTurnos/LEEME.txt`](RelojTurnos/LEEME.txt).

## Actualizaciones automáticas (desde la v1.7)

Al abrir el juego (y al volver al menú, como mucho cada 30 min, o con el botón **Buscar ahora**), el mod lee [`actualizacion.json`](actualizacion.json). Si hay una versión más nueva, la descarga y queda lista para la próxima vez que abras el juego.

Para no abusar del límite de la API de GitHub, cada PC hace como mucho 10 consultas por hora, con al menos 60 s entre ellas. Usa peticiones condicionales (una respuesta "sin cambios" no cuenta para el límite), respeta los avisos de límite de GitHub y, mientras tanto, usa el servidor normal de archivos.

**Solo se instalan versiones firmadas:**

- `actualizacion.json` lleva una firma RSA-SHA256 del mensaje `reloj_turnos|<versión>|<sha256 del archivo>`.
- El mod la comprueba con la clave pública que lleva dentro ([`clave_publica.pem`](clave_publica.pem)), y luego comprueba que el archivo descargado coincide con ese sha256.
- La clave privada no está en este repositorio ni en ningún servidor: solo la tiene el autor en su PC.
- Si alguien modificara este repositorio o la descarga, la firma no cuadraría y el mod no instalaría nada.

Se puede elegir en el menú del mod: **Automáticas** (por defecto), **Preguntar antes** o **Desactivadas**.

## Seguridad

- Todo el mod es texto (GDScript, `.cfg`, `.bat`): no hay `.exe` ni `.dll`.
- No modifica archivos del juego. Solo crea un `override.cfg` junto al ejecutable para que el juego cargue `reloj_turnos.gd`.
- Lo único que sale de tu PC es la consulta de actualizaciones a GitHub.

No es un mod oficial ni está afiliado a Mike Klubnika ni a CRITICAL REFLEX. Este repositorio no contiene archivos del juego.
