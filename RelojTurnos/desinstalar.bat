@echo off
setlocal
rem Desinstala el Reloj de Turnos: borra el override.cfg que creo instalar.bat.
rem Despues puedes borrar la carpeta RelojTurnos.

set "OVR=%~dp0..\override.cfg"

if not exist "%OVR%" goto :nada
findstr /c:"RelojTurnos=" "%OVR%" >nul
if errorlevel 1 goto :no_es_nuestro

del "%OVR%"
echo.
echo Desinstalado. El juego vuelve a funcionar sin el mod.
echo Ya puedes borrar la carpeta RelojTurnos si quieres.
echo.
pause
exit /b 0

:nada
echo.
echo No hay override.cfg: el mod no estaba instalado.
echo.
pause
exit /b 0

:no_es_nuestro
echo.
echo El override.cfg que hay no es de este mod. No lo toco.
echo.
pause
exit /b 1
