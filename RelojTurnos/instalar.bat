@echo off
setlocal
rem Instala el Reloj de Turnos: crea override.cfg junto a "Buckshot Roulette.exe"
rem con una sola linea que le dice al juego que cargue reloj_turnos.gd.
rem No modifica ningun archivo del juego.

set "MOD=%~dp0"
set "JUEGO=%~dp0.."
set "OVR=%JUEGO%\override.cfg"

if not exist "%JUEGO%\Buckshot Roulette.exe" goto :no_juego
if exist "%OVR%" goto :ya_existe

set "RUTA=%MOD%reloj_turnos.gd"
set "RUTA=%RUTA:\=/%"

echo [autoload]>"%OVR%"
echo.>>"%OVR%"
echo RelojTurnos="*%RUTA%">>"%OVR%"

echo.
echo Instalado. Se ha creado:
echo   %OVR%
echo.
echo Abre el juego. Para desinstalar, ejecuta desinstalar.bat
echo.
pause
exit /b 0

:no_juego
echo.
echo No encuentro "Buckshot Roulette.exe" en la carpeta de arriba.
echo La carpeta RelojTurnos tiene que estar DENTRO de "Buckshot Roulette_windows",
echo junto al .exe del juego.
echo.
pause
exit /b 1

:ya_existe
findstr /c:"RelojTurnos=" "%OVR%" >nul
if not errorlevel 1 goto :ya_instalado
echo.
echo Ya existe un override.cfg, seguramente de otro mod.
echo Para no romperlo no lo toco. Si quieres usar los dos mods a la vez,
echo hay que juntar las lineas a mano: mira el README.
echo.
pause
exit /b 1

:ya_instalado
echo.
echo El Reloj de Turnos ya estaba instalado.
echo.
pause
exit /b 0
