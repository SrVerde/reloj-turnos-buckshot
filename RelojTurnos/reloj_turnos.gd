extends Node
# =============================================================================
#  RELOJ DE TURNOS para el multijugador de Buckshot Roulette (Steam v2.2.0.6)
# =============================================================================
#  Cada jugador tiene una BOLSA de tiempo por ronda (como en el ajedrez).
#  Solo corre mientras es su turno y tiene el control: se para durante
#  disparos, animaciones de objetos, la recarga de la escopeta y el reparto
#  de objetos.
#
#  Al terminar cada turno con normalidad se suma un INCREMENTO a la bolsa
#  (como en el ajedrez Fischer). Coger la escopeta no gasta reloj, y cada vez
#  que recuperas el control hay unos instantes de gracia (0,5 s por defecto).
#  Ajuste personal: durante tu turno, el puntero puede seguir visible (o
#  marcarse con un puntito) cuando el juego lo oculta.
#
#  Cuando la bolsa llega a 0, el jugador entra en PRORROGA: en cada turno
#  tiene unos pocos segundos. Si los agota, PIERDE UNA VIDA y pasa el turno.
#
#  Como funciona por dentro:
#   - El ANFITRION es el unico que cuenta el tiempo y decide las penalizaciones
#     (igual que el resto del multijugador del juego).
#   - Para pasar el turno usa el paquete "timeout exceeded" que el propio
#     juego ya trae (su sistema oficial de tiempo limite, que viene desactivado).
#   - Para que todos vean los relojes y apliquen la vida perdida, el anfitrion
#     publica el estado en los datos del lobby de Steam (clave "reloj_turnos").
#   - Todos los jugadores necesitan el mod. Para evitar mezclas, el mod cambia
#     la version que el juego compara al unirse: con mod solo podras jugar con
#     gente que tambien lo tenga (y sin mod, con gente sin mod).
#
#  Ajustes: solo dentro del multijugador. En el lobby, la fila amarilla
#  "RELOJ DE TURNOS" de la columna de opciones (o la tecla elegida, F8 por
#  defecto) abre la pantalla del mod; en la partida, la fila amarilla del menu
#  de pausa. El anfitrion decide los de la partida (la sala los ve en esa
#  fila antes de empezar); cada uno decide los personales. Se guardan en
#  reloj_turnos.cfg. Durante la partida los de la partida estan bloqueados.
#  La interfaz usa la fuente y la composicion del juego, en amarillo APG.
#
#  Actualizaciones: busca versiones nuevas en el GitHub de SrVerde y solo
#  instala las firmadas con su clave (ver "Actualizador" mas abajo).
#
#  No modifica ningun archivo del juego. No usa internet mas alla de lo que
#  el juego ya hace con Steam. Se desactiva solo si la version no es v2.2.0.6.
# =============================================================================

const VERSION_JUEGO_ESPERADA := "v2.2.0.6"
const ETIQUETA_VERSION := "+relojturnos3"
const CLAVE_LOBBY := "reloj_turnos"

# --- Actualizaciones ---------------------------------------------------------
# El mod consulta este archivo en el GitHub de SrVerde. Solo instala una version
# si su firma es valida con la clave publica de abajo (la privada solo la tiene
# SrVerde en su PC) y el contenido descargado coincide con el hash firmado.
const VERSION_MOD := "1.8.2"
const URL_MANIFIESTO := "https://raw.githubusercontent.com/SrVerde/reloj-turnos-buckshot/main/actualizacion.json"
# Primero se pregunta a la API de GitHub (ve la version nueva al instante).
# Para no abusar de su limite (60 consultas/hora por conexion):
#  - peticiones condicionales (ETag): si no hay cambios, GitHub responde 304
#    y esa respuesta NO cuenta para el limite;
#  - como mucho 10 consultas por hora y 60 s entre consultas en cada PC;
#  - si GitHub dice que se alcanzo el limite, se espera a la hora que indica;
#  - mientras tanto (o si la API falla) se usa URL_MANIFIESTO, que no tiene
#    ese limite pero puede tardar unos minutos en mostrar lo nuevo.
const URL_API_MANIFIESTO := "https://api.github.com/repos/SrVerde/reloj-turnos-buckshot/contents/actualizacion.json?ref=main"
const API_MAX_POR_HORA := 10
const API_SEGUNDOS_ENTRE_CONSULTAS := 60
const SEGUNDOS_ENTRE_REVISIONES_AUTO := 1800
const PREFIJO_DESCARGAS := "https://raw.githubusercontent.com/SrVerde/reloj-turnos-buckshot/"
const CLAVE_PUBLICA := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAubQts2WrHVAN+KymQ6+w
ahhx2S8L740FxEMPW/nFvtV6zZzarFa4sDBXWsJY0JzhX2V6vNPzAjYQLtSp6xiP
rFfytCUPweLJDfHpvn5WV2abYOQtaxTyIn/suTLaZ+d1MorHVcMxB0ElxU6prQ5a
pljaCKYrY9BlEorxCp7ae2Kwz3GsnloSWk3iIIQhs6xnJmysuE6jDv8z58PxIqYk
CHsa+uzMRFHOwgC83H2lX/KNMnPEa7PBZMUdx1t8OoC2seeZy5U//dpTC2nL6gJ2
iVRN+0UOWa17k9KTu9cXtrUzcTZ4xKhgpwuhzGEmDGfudi17452UCBMAZ5NPiXvo
BN8TZ+9BWTWuJb78GseCfVgTQNUC0PqET8epoldo7sEjOIP6HvVVbMqBxH03gwaZ
8pCwGA+U8YNSIOryl9ypexEvVhijsJygq/rBcBJekD6DLh1i6LmUcNTOWnDNn4cC
9+DN/7OVbbwY6rLWLGUPwoOUpHSHJ70wvz25xLa0k51pAgMBAAE=
-----END PUBLIC KEY-----"""
const MODOS_ACTUALIZACION := ["automaticas", "preguntar", "desactivadas"]
const NOMBRES_ACTUALIZACION := ["Automaticas", "Preguntar antes", "Desactivadas"]
const CLAVE_LOBBY_AJUSTES := "reloj_turnos_ajustes"
# El mod solo trabaja en estas escenas del juego (menu principal, lobby y
# partida multijugador). En el modo de un jugador y el resto queda dormido:
# no revisa nodos, no dibuja nada y no escucha teclas.
const ESCENAS_DEL_MOD := ["menu", "mp_lobby", "mp_main"]   # el de un jugador es "main"
const SCRIPT_ESTADO_PARTIDA := "MP_GameStateManager.gd"
const SCRIPT_LOBBY := "MP_LobbyManager.gd"
# Tecla para abrir el menu (ajuste personal). Muchas apps (Discord...) usan
# teclas F globales, asi que se puede cambiar o desactivar y usar el boton.
const TECLAS := {"F6": KEY_F6, "F7": KEY_F7, "F8": KEY_F8, "F9": KEY_F9, "F10": KEY_F10, "Ninguna": KEY_NONE}
const NOMBRES_TECLA := ["F6", "F7", "F8", "F9", "F10", "Ninguna"]
const SCRIPT_MENU_PRINCIPAL := "MenuManager.gd"
const SEGUNDOS_COGER_ESCOPETA := 1.95       # animacion de coger la escopeta: no gasta reloj
const SEGUNDOS_PERMISOS_INICIO := 0.3       # al empezar el turno el juego tarda 0,3 s en mostrar el puntero
const POR_DEFECTO := {"activado": true, "bolsa": 30.0, "incremento": 2.0, "prorroga": 5.0, "vidas": 1, "rellenar": true, "gracia": 0.5}
# Preset competitivo para la personalizacion de la sala (menu del juego).
# Ronda 1, 2, 3: vidas fijas 3/4/5 y objetos por carga 0/2/3 (con 0 se salta el
# reparto). Limites por jugador para los objetos que mas deciden una ronda.
# Los cartuchos se dejan al azar, como en el juego normal.
const PRESET_VIDAS := [3, 4, 5]
const PRESET_OBJETOS_POR_CARGA := [0, 2, 3]
const PRESET_LIMITES := {1: 1, 8: 2, 9: 2}   # id de objeto -> maximo por jugador (1 sierra, 8 adrenalina, 9 inversor)
const SCRIPT_PERSONALIZACION := "MP_MatchCustomization.gd"
const MODOS := {
	"Relampago": {"bolsa": 30.0, "incremento": 2.0, "prorroga": 5.0},   # por defecto
	"Recomendado": {"bolsa": 45.0, "incremento": 3.0, "prorroga": 8.0},
	"Holgado": {"bolsa": 60.0, "incremento": 5.0, "prorroga": 10.0},
}
const SEGUNDOS_ENTRE_PUBLICACIONES := 0.5
const SEGUNDOS_FAILSAFE_ANIMACION := 20.0   # si una animacion de objeto se "atasca", el reloj vuelve a correr
const SEGUNDOS_ANTES_DE_VICTORIA := 2.5     # espera para que se vea la muerte antes de terminar la ronda

# --- Configuracion (se lee de reloj_turnos.cfg; solo cuenta la del anfitrion) ---
var cfg_bolsa := 30.0
var cfg_incremento := 2.0
var cfg_prorroga := 5.0
var cfg_vidas := 1
var cfg_rellenar_cada_ronda := true
var cfg_activado := true
var cfg_gracia := 0.5             # segundos sin descontar cada vez que recuperas el control
var cfg_mostrar_relojes := true   # ajuste personal (no depende del anfitrion)
var cfg_actualizaciones := "automaticas"   # ajuste personal
var cfg_tecla := "F8"             # ajuste personal: tecla para abrir el menu del mod
var cfg_puntero := "visible"      # ajuste personal: "visible", "puntito" o "juego" (cuando el juego oculta el puntero)
const MODOS_PUNTERO := ["visible", "puntito", "juego"]
const NOMBRES_PUNTERO := ["Siempre visible", "Puntito", "Como el juego (se oculta)"]
var ruta_cfg := ""

var desactivado := false
var steam: Object = null
var gs: Node = null          # MP_GameStateManager de la partida en curso
var lobby: Node = null       # LobbyManager (sala de espera)
var personalizacion: Node = null   # MP_MatchCustomization (menu de personalizacion de la sala)
var menu_principal: Node = null    # MenuManager (menu principal del juego)
var ajustes_anfitrion := {}  # lo que el anfitrion publica en el lobby (lo ven los demas)
var ultimo_texto_ajustes := ""
var t_ajustes := 0.0

# --- Estado del anfitrion ---
var bolsa := {}              # socket -> segundos de bolsa
var en_prorroga := {}        # socket -> bool
var restante_turno := {}     # socket -> segundos de prorroga que le quedan en este turno
var atascado := {}           # socket -> segundos seguidos en animacion de objeto
var ultimo_socket := -1
var ultima_ronda := -999
var cargando_antes := false
var penalizado_este_turno := false
var id_partida := 0
var id_evento := 0
var evento := {}
var t_publicar := 0.0
var publicar_ya := false
var socket_corriendo := -1
var turno_abierto := -1      # socket cuyo turno esta en curso (para darle el incremento al acabar)
var control_antes := {}      # socket -> tenia el control el fotograma anterior
var gracia_restante := {}    # socket -> segundos de gracia que quedan
var inicio_de_turno := false
var escopeta_t := {}         # socket -> segundos con la escopeta en la mano (no se cobra la animacion)

# --- Estado de cada jugador (anfitrion incluido) para pintar y aplicar eventos ---
var partida_vista := -1
var evento_aplicado := 0
var datos := {}
var ms_datos := 0
var ultimo_texto_lobby := ""

# --- Interfaz: ver la seccion "Interfaz" mas abajo ---



func _ready() -> void:
	if Engine.has_singleton("Steam"):
		steam = Engine.get_singleton("Steam")
	_cargar_config()

	var gv := get_node_or_null("/root/GlobalVariables")
	if gv == null or str(gv.get("version_to_check")) != VERSION_JUEGO_ESPERADA:
		desactivado = true
		print("[reloj_turnos] Version del juego no soportada (",
			gv.get("version_to_check") if gv else "?", "). El mod queda desactivado.")
		# Aun asi busca actualizaciones: una version nueva del mod puede arreglarlo.
		_buscar_actualizacion()
		return
	# Solo pueden jugar juntos los que tienen el mod (y los que no, entre ellos).
	gv.version_to_check = VERSION_JUEGO_ESPERADA + ETIQUETA_VERSION

	_crear_interfaz()
	_buscar_actualizacion()
	print("[reloj_turnos] v", VERSION_MOD, " cargado. Bolsa: ", cfg_bolsa, " s, incremento: ", cfg_incremento, " s, prorroga: ", cfg_prorroga,
		" s, vidas por penalizacion: ", cfg_vidas)


# =============================================================================
#  Actualizador
# =============================================================================
var act_estado := ""          # texto para el menu
var act_pendiente := {}       # manifiesto valido de una version mas nueva
var act_instalada := ""       # version ya instalada (se usa al reiniciar el juego)
var act_descargando := false

func _version_mayor(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in range(maxi(pa.size(), pb.size())):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


var act_buscando := false
var est := {"etag": "", "manifiesto": "", "consultas_api": [], "bloqueo_hasta": 0, "ultima_revision": 0}

func _ahora() -> int:
	return int(Time.get_unix_time_from_system())


func _ruta_estado() -> String:
	return get_script().resource_path.get_base_dir().path_join("reloj_turnos_estado.cfg")


func _cargar_estado() -> void:
	var cf := ConfigFile.new()
	if cf.load(_ruta_estado()) != OK:
		return
	for k in est.keys():
		est[k] = cf.get_value("actualizador", k, est[k])


func _guardar_estado() -> void:
	var cf := ConfigFile.new()
	for k in est.keys():
		cf.set_value("actualizador", k, est[k])
	cf.save(_ruta_estado())


# Segundos que faltan para poder volver a preguntar a la API (0 = ya se puede).
func _espera_api() -> int:
	var ahora := _ahora()
	var recientes: Array = []
	for t in est["consultas_api"]:
		if int(t) > ahora - 3600:
			recientes.append(int(t))
	est["consultas_api"] = recientes
	var espera := maxi(0, int(est["bloqueo_hasta"]) - ahora)
	if not recientes.is_empty():
		espera = maxi(espera, int(recientes.max()) + API_SEGUNDOS_ENTRE_CONSULTAS - ahora)
	if recientes.size() >= API_MAX_POR_HORA:
		espera = maxi(espera, int(recientes.min()) + 3600 - ahora)
	return espera


func _buscar_actualizacion(manual := false) -> void:
	if cfg_actualizaciones == "desactivadas" and not manual:
		act_estado = "Búsqueda automática desactivada."
		return
	if act_buscando or act_descargando or act_instalada != "":
		return
	if est["etag"] == "" and est["ultima_revision"] == 0:
		_cargar_estado()
	if manual and _espera_api() > 0:
		return   # el boton ya muestra la cuenta atras
	est["ultima_revision"] = _ahora()
	if _espera_api() > 0:
		_pedir_manifiesto(URL_MANIFIESTO, false)   # sin gastar consultas de la API
	else:
		_pedir_manifiesto(URL_API_MANIFIESTO, true)


func _pedir_manifiesto(url: String, por_api: bool) -> void:
	act_buscando = true
	act_estado = "Buscando actualizaciones..."
	var cabeceras := PackedStringArray(["User-Agent: RelojTurnos-mod/" + VERSION_MOD])
	if por_api:
		cabeceras.append("Accept: application/vnd.github.raw+json")
		cabeceras.append("X-GitHub-Api-Version: 2022-11-28")
		if str(est["etag"]) != "" and str(est["manifiesto"]) != "":
			cabeceras.append("If-None-Match: " + str(est["etag"]))
		est["consultas_api"].append(_ahora())
	_guardar_estado()
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(func(resultado, codigo, cab, cuerpo):
		http.queue_free()
		_al_recibir_respuesta(por_api, resultado, codigo, cab, cuerpo))
	if http.request(url, cabeceras) != OK:
		act_buscando = false
		act_estado = "No se pudo buscar actualizaciones."


func _al_recibir_respuesta(por_api: bool, resultado: int, codigo: int, cab: PackedStringArray, cuerpo: PackedByteArray) -> void:
	act_buscando = false
	if por_api:
		var h := {}
		for linea in cab:
			var i := linea.find(":")
			if i > 0:
				h[linea.substr(0, i).strip_edges().to_lower()] = linea.substr(i + 1).strip_edges()
		if resultado == HTTPRequest.RESULT_SUCCESS and codigo == 304 and str(est["manifiesto"]) != "":
			cuerpo = str(est["manifiesto"]).to_utf8_buffer()   # sin cambios: no cuenta para el limite
			codigo = 200
		elif resultado == HTTPRequest.RESULT_SUCCESS and codigo == 200:
			est["etag"] = str(h.get("etag", ""))
			est["manifiesto"] = cuerpo.get_string_from_utf8()
			_guardar_estado()
		else:
			if codigo == 403 or codigo == 429:
				var reset := int(h.get("x-ratelimit-reset", "0"))
				var reintentar := int(h.get("retry-after", "0"))
				# Como mucho 1 hora (es lo que dura la ventana del limite de GitHub).
				est["bloqueo_hasta"] = mini(maxi(reset, _ahora() + maxi(reintentar, 600)), _ahora() + 3600)
				_guardar_estado()
				print("[reloj_turnos] La API de GitHub pide esperar; se usa el servidor normal.")
			_pedir_manifiesto(URL_MANIFIESTO, false)
			return
	_al_recibir_manifiesto(resultado, codigo, cuerpo)


func _al_recibir_manifiesto(resultado: int, codigo: int, cuerpo: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		act_estado = "No se pudo comprobar (¿sin conexión?)."
		print("[reloj_turnos] Actualizaciones: error de red ", resultado, "/", codigo)
		return
	var m = JSON.parse_string(cuerpo.get_string_from_utf8())
	if typeof(m) != TYPE_DICTIONARY or not m.has_all(["version", "url", "sha256", "firma"]):
		act_estado = "Respuesta de actualización no válida."
		return
	var version := str(m["version"])
	if not _version_mayor(version, VERSION_MOD):
		act_estado = "al día."
		return
	if not _firma_valida(version, str(m["sha256"]), str(m["firma"])) \
			or not str(m["url"]).begins_with(PREFIJO_DESCARGAS):
		act_estado = "Se ignoró una actualización con firma NO válida."
		print("[reloj_turnos] AVISO: manifiesto de actualizacion con firma no valida. Ignorado.")
		return
	act_pendiente = m
	print("[reloj_turnos] Hay una version nueva firmada: ", version)
	if cfg_actualizaciones == "automaticas":
		_descargar_actualizacion()
	else:
		act_estado = "hay una versión nueva: %s." % version


func _firma_valida(version: String, sha256: String, firma_b64: String) -> bool:
	var clave := CryptoKey.new()
	if clave.load_from_string(CLAVE_PUBLICA, true) != OK:
		return false
	var firma := Marshalls.base64_to_raw(firma_b64)
	if firma.is_empty():
		return false
	var mensaje := ("reloj_turnos|%s|%s" % [version, sha256.to_lower()]).sha256_buffer()
	return Crypto.new().verify(HashingContext.HASH_SHA256, mensaje, firma, clave)


func _descargar_actualizacion() -> void:
	if act_pendiente.is_empty() or act_descargando or act_instalada != "":
		return
	act_descargando = true
	act_estado = "Descargando la versión %s..." % str(act_pendiente["version"])
	var http := HTTPRequest.new()
	http.timeout = 30.0
	add_child(http)
	http.request_completed.connect(func(resultado, codigo, _cab, cuerpo):
		http.queue_free()
		_al_recibir_archivo(resultado, codigo, cuerpo))
	if http.request(str(act_pendiente["url"])) != OK:
		act_descargando = false
		act_estado = "No se pudo descargar la actualización."


func _al_recibir_archivo(resultado: int, codigo: int, cuerpo: PackedByteArray) -> void:
	act_descargando = false
	var version := str(act_pendiente["version"])
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or cuerpo.is_empty():
		act_estado = "Falló la descarga de la versión %s." % version
		return
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(cuerpo)
	if hc.finish().hex_encode() != str(act_pendiente["sha256"]).to_lower():
		act_estado = "La descarga no coincide con la firma. No se instalo."
		print("[reloj_turnos] AVISO: el archivo descargado no coincide con el hash firmado. No se instalo.")
		return
	var ruta: String = get_script().resource_path
	var anterior := ruta + ".anterior"
	DirAccess.copy_absolute(ruta, anterior)
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		act_estado = "No se pudo escribir la actualización (¿permisos de la carpeta?)."
		return
	f.store_buffer(cuerpo)
	f.close()
	act_instalada = version
	act_estado = "Versión %s instalada. Reinicia el juego para usarla." % version
	print("[reloj_turnos] Actualizado a la version ", version, ". Se usara al reiniciar el juego.")
	if aviso != null:
		_mostrar_aviso("RELOJ DE TURNOS ACTUALIZADO A v%s: REINICIA EL JUEGO" % version)


func _cargar_config() -> void:
	ruta_cfg = get_script().resource_path.get_base_dir().path_join("reloj_turnos.cfg")
	var cf := ConfigFile.new()
	if cf.load(ruta_cfg) != OK:
		print("[reloj_turnos] No se encontro ", ruta_cfg, "; uso los valores por defecto.")
		return
	cfg_activado = bool(cf.get_value("reloj", "activado", cfg_activado))
	cfg_bolsa = clampf(float(cf.get_value("reloj", "bolsa_segundos", cfg_bolsa)), 10.0, 1800.0)
	cfg_incremento = clampf(float(cf.get_value("reloj", "incremento_segundos", cfg_incremento)), 0.0, 60.0)
	cfg_prorroga = clampf(float(cf.get_value("reloj", "prorroga_segundos", cfg_prorroga)), 3.0, 300.0)
	cfg_vidas = clampi(int(cf.get_value("reloj", "vidas_por_penalizacion", cfg_vidas)), 1, 6)
	cfg_rellenar_cada_ronda = bool(cf.get_value("reloj", "rellenar_bolsa_cada_ronda", cfg_rellenar_cada_ronda))
	cfg_gracia = clampf(float(cf.get_value("reloj", "gracia_segundos", cfg_gracia)), 0.0, 1.5)
	cfg_mostrar_relojes = bool(cf.get_value("personal", "mostrar_relojes", cfg_mostrar_relojes))
	var ma := str(cf.get_value("personal", "actualizaciones", cfg_actualizaciones))
	cfg_actualizaciones = ma if ma in MODOS_ACTUALIZACION else "automaticas"
	var t := str(cf.get_value("personal", "tecla", cfg_tecla))
	cfg_tecla = t if TECLAS.has(t) else "F8"
	if cf.has_section_key("personal", "puntero"):
		var m := str(cf.get_value("personal", "puntero", cfg_puntero))
		cfg_puntero = m if m in MODOS_PUNTERO else "visible"
	elif cf.has_section_key("personal", "puntito_puntero"):   # cfg de la v1.3
		cfg_puntero = "puntito" if bool(cf.get_value("personal", "puntito_puntero", true)) else "juego"


func _guardar_config() -> void:
	var cf := ConfigFile.new()
	cf.set_value("reloj", "activado", cfg_activado)
	cf.set_value("reloj", "bolsa_segundos", int(cfg_bolsa))
	cf.set_value("reloj", "incremento_segundos", int(cfg_incremento))
	cf.set_value("reloj", "prorroga_segundos", int(cfg_prorroga))
	cf.set_value("reloj", "vidas_por_penalizacion", cfg_vidas)
	cf.set_value("reloj", "rellenar_bolsa_cada_ronda", cfg_rellenar_cada_ronda)
	cf.set_value("reloj", "gracia_segundos", snappedf(cfg_gracia, 0.1))
	cf.set_value("personal", "mostrar_relojes", cfg_mostrar_relojes)
	cf.set_value("personal", "puntero", cfg_puntero)
	cf.set_value("personal", "tecla", cfg_tecla)
	cf.set_value("personal", "actualizaciones", cfg_actualizaciones)
	var err := cf.save(ruta_cfg)
	if err != OK:
		print("[reloj_turnos] No se pudo guardar ", ruta_cfg, " (error ", err, ")")
	ultimo_texto_ajustes = ""   # que el anfitrion vuelva a publicar sus ajustes


var escena_actual: Node = null
var escena_activa := false
var t_rebusqueda := 0.0

# Se llama solo cuando cambia la escena del juego.
func _al_cambiar_escena(esc: Node) -> void:
	escena_actual = esc
	var ruta := str(esc.scene_file_path) if esc != null else ""
	# Normalmente es "res://scenes/menu.tscn"; si el juego la cargara con el
	# nombre exportado ("export-<hash>-menu.scn") tambien se reconoce.
	var nombre := ruta.get_file().get_basename()
	escena_activa = false
	for e in ESCENAS_DEL_MOD:
		if nombre == e or nombre.ends_with("-" + e):
			escena_activa = true
	gs = null
	lobby = null
	personalizacion = null
	menu_principal = null
	pantalla = null
	repetir_accion = Callable()
	puntero_forzado = false
	if puntito != null:
		puntito.visible = false
	_ocultar_relojes()
	capa.visible = escena_activa
	if escena_activa and nombre.ends_with("menu") and escena_actual != null \
			and _ahora() - int(est["ultima_revision"]) >= SEGUNDOS_ENTRE_REVISIONES_AUTO:
		_buscar_actualizacion()
	if escena_activa:
		_buscar_nodos(esc)
		t_rebusqueda = 1.0   # una segunda busqueda por si el juego anade nodos despues


# Recorre la escena una vez buscando los pocos nodos del juego que usa el mod.
func _buscar_nodos(raiz: Node) -> void:
	if raiz == null:
		return
	var pendientes: Array[Node] = [raiz]
	while not pendientes.is_empty():
		var n: Node = pendientes.pop_back()
		_revisar_nodo(n)
		pendientes.append_array(n.get_children())


func _revisar_nodo(n: Node) -> void:
	var s = n.get_script()
	if s == null:
		return
	var ruta := str(s.resource_path)
	if ruta.ends_with(SCRIPT_ESTADO_PARTIDA):
		if gs != n:
			gs = n
			_reiniciar_partida()
			_cerrar_menu()
	elif ruta.ends_with(SCRIPT_LOBBY):
		lobby = n
	elif ruta.ends_with(SCRIPT_PERSONALIZACION):
		personalizacion = n
	elif ruta.ends_with(SCRIPT_MENU_PRINCIPAL):
		menu_principal = n


func _reiniciar_partida() -> void:
	bolsa.clear(); en_prorroga.clear(); restante_turno.clear(); atascado.clear()
	ultimo_socket = -1
	ultima_ronda = -999
	cargando_antes = false
	penalizado_este_turno = false
	id_partida = randi_range(1, 999999)
	id_evento = 0
	evento = {"id": 0, "socket": -1, "dano": 0, "final": false}
	t_publicar = 0.0
	publicar_ya = true
	socket_corriendo = -1
	turno_abierto = -1
	escopeta_t.clear()
	control_antes.clear()
	gracia_restante.clear()
	partida_vista = -1
	evento_aplicado = 0
	datos = {}
	ultimo_texto_lobby = ""


# =============================================================================
#  Bucle principal
# =============================================================================
func _process(delta: float) -> void:
	if desactivado:
		return
	var esc := get_tree().current_scene
	if esc != escena_actual:
		_al_cambiar_escena(esc)
	if not escena_activa:
		return   # modo un jugador u otra escena: el mod no hace nada
	if t_rebusqueda > 0.0:
		t_rebusqueda -= delta
		if t_rebusqueda <= 0.0:
			_buscar_nodos(escena_actual)
	if gs != null and (not is_instance_valid(gs) or not gs.is_inside_tree()):
		gs = null
	if lobby != null and (not is_instance_valid(lobby) or not lobby.is_inside_tree()):
		lobby = null
	if personalizacion != null and (not is_instance_valid(personalizacion) or not personalizacion.is_inside_tree()):
		personalizacion = null
	if menu_principal != null and (not is_instance_valid(menu_principal) or not menu_principal.is_inside_tree()):
		menu_principal = null
	var gsteam := get_node_or_null("/root/GlobalSteam")
	var en_sala := gsteam != null and steam != null and int(gsteam.LOBBY_ID) > 0
	var soy_anfitrion := en_sala and int(gsteam.STEAM_ID) == int(gsteam.HOST_ID)

	_tick_ajustes(delta, gsteam, en_sala, soy_anfitrion)

	_actualizar_puntero()

	if gs == null or not en_sala:
		_ocultar_relojes()
		_pintar_aviso(delta)
		return

	if soy_anfitrion:
		_tick_anfitrion(delta, gsteam)
	else:
		_leer_lobby(gsteam)
	_pintar(delta)


# El juego oculta el puntero cuando no tienes acciones disponibles, pero el raton
# se sigue moviendo por debajo (nunca lo recoloca). Segun el ajuste personal:
#  - "visible": durante tu turno el puntero del juego no desaparece.
#  - "puntito": un punto pequeno marca donde esta el raton.
#  - "juego":   comportamiento original.
# Es solo visual: el juego decide si puedes interactuar con su propia variable
# (cursor_visible), no mirando si el puntero se ve.
var puntero_forzado := false

func _actualizar_puntero() -> void:
	var cursor = null
	var mi_turno := false
	if gs != null and not menu_abierto():
		for p in _propiedades():
			if p != null and is_instance_valid(p) and bool(p.is_active):
				cursor = p.get("cursor")
				var cam = p.get("camera_look")
				mi_turno = int(p.socket_number) == int(gs.MAIN_active_current_turn_socket) \
					and int(p.health_current) > 0 \
					and not (cursor != null and bool(cursor.get("controller_active"))) \
					and not (cam != null and bool(cam.get("looking_active")))
				break
	var oculto := Input.get_mouse_mode() == Input.MOUSE_MODE_HIDDEN

	# Devolver el control al juego cuando ya no toca forzarlo.
	if puntero_forzado and (gs == null or not mi_turno or cfg_puntero != "visible" \
			or (cursor != null and bool(cursor.get("cursor_visible")))):
		puntero_forzado = false
		if gs != null and cursor != null and not bool(cursor.get("cursor_visible")) \
				and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
			oculto = true

	if mi_turno and oculto and cfg_puntero == "visible":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		puntero_forzado = true
		oculto = false

	puntito.visible = mi_turno and oculto and cfg_puntero == "puntito"
	if puntito.visible:
		puntito.position = get_viewport().get_mouse_position() - puntito.size / 2.0


func _propiedades() -> Array:
	var ih = gs.get("instance_handler")
	if ih == null:
		return []
	var arr = ih.get("instance_property_array")
	return arr if arr != null else []


func _prop(socket: int) -> Node:
	for p in _propiedades():
		if p != null and is_instance_valid(p) and int(p.socket_number) == socket:
			return p
	return null


# =============================================================================
#  Anfitrion: cuenta el tiempo y decide
# =============================================================================
func _rellenar(socket: int) -> void:
	bolsa[socket] = cfg_bolsa
	en_prorroga[socket] = false
	restante_turno[socket] = cfg_prorroga
	atascado[socket] = 0.0


func _tick_anfitrion(delta: float, gsteam: Node) -> void:
	# Reloj desactivado en los ajustes del anfitrion: no se cuenta nada.
	if not cfg_activado:
		bolsa.clear()
		socket_corriendo = -1
		t_publicar -= delta
		if publicar_ya or t_publicar <= 0.0:
			_publicar(gsteam)
		return

	# Nueva ronda: se rellenan las bolsas (o solo se crean, si no se rellenan).
	var ronda := int(gs.MAIN_active_round_index)
	if ronda != ultima_ronda:
		turno_abierto = -1
		var primera := ultima_ronda == -999
		ultima_ronda = ronda
		for p in _propiedades():
			var s := int(p.socket_number)
			if primera or cfg_rellenar_cada_ronda or not bolsa.has(s):
				_rellenar(s)
		ultimo_socket = -1
		publicar_ya = true
	for p in _propiedades():
		if not bolsa.has(int(p.socket_number)):
			_rellenar(int(p.socket_number))

	# Cada recarga de escopeta cuenta como turno nuevo aunque repita jugador.
	var cargando := bool(gs.MAIN_shotgun_loading_in_progress)
	if cargando and not cargando_antes:
		_cerrar_turno()
		ultimo_socket = -1
	cargando_antes = cargando

	socket_corriendo = -1
	var s_actual := int(gs.MAIN_active_current_turn_socket)
	var p: Node = _prop(s_actual)
	if p != null:
		if s_actual != ultimo_socket:
			_cerrar_turno()
			if ultimo_socket >= 0:
				control_antes[ultimo_socket] = false
			control_antes[s_actual] = false
			inicio_de_turno = true
			ultimo_socket = s_actual
			restante_turno[s_actual] = cfg_prorroga
			atascado[s_actual] = 0.0
			penalizado_este_turno = false
			publicar_ya = true

		if bool(p.has_turn) and not penalizado_este_turno and turno_abierto != s_actual:
			turno_abierto = s_actual
		# Gracia: cada vez que el jugador recupera el control (empieza el turno,
		# termina la animacion de un objeto, sobrevive a un disparo de fogueo,
		# empieza a elegir con la adrenalina...), unos instantes no cuentan.
		var control := bool(p.has_turn) and (not bool(p.is_interacting_with_item) or bool(p.is_on_secondary_interaction))
		if control and not bool(control_antes.get(s_actual, false)):
			gracia_restante[s_actual] = cfg_gracia + (SEGUNDOS_PERMISOS_INICIO if inicio_de_turno else 0.0)
			inicio_de_turno = false
		control_antes[s_actual] = control
		if not penalizado_este_turno and _reloj_corre(p, delta):
			socket_corriendo = s_actual
			if not en_prorroga[s_actual]:
				bolsa[s_actual] -= delta
				if bolsa[s_actual] <= 0.0:
					# Se acabo la bolsa: entra en prorroga en este mismo turno.
					var sobrante: float = -bolsa[s_actual]
					bolsa[s_actual] = 0.0
					en_prorroga[s_actual] = true
					restante_turno[s_actual] = cfg_prorroga - sobrante
					publicar_ya = true
			else:
				restante_turno[s_actual] -= delta
				if restante_turno[s_actual] <= 0.0:
					restante_turno[s_actual] = 0.0
					penalizado_este_turno = true
					_penalizar(p)

	t_publicar -= delta
	if publicar_ya or t_publicar <= 0.0:
		_publicar(gsteam)


# Incremento (como en el ajedrez): al terminar el turno con normalidad se suman
# unos segundos a la bolsa. Si estaba en prorroga, sale de ella con esos segundos.
# No hay incremento si el turno acabo por penalizacion.
func _cerrar_turno() -> void:
	var s := turno_abierto
	turno_abierto = -1
	if s < 0 or penalizado_este_turno or cfg_incremento <= 0.0 or not bolsa.has(s):
		return
	bolsa[s] = float(bolsa[s]) + cfg_incremento
	en_prorroga[s] = false
	restante_turno[s] = cfg_prorroga
	publicar_ya = true


func _reloj_corre(p: Node, delta: float) -> bool:
	# Ojo: no se usa MAIN_active_running_intro. El juego no lo pone a false si
	# la sala tiene "saltar intro", y el reloj se quedaba parado para siempre.
	# Durante la intro nadie tiene turno, asi que no hace falta.
	if bool(gs.MAIN_running_win_routine) or bool(gs.MAIN_shotgun_loading_in_progress) \
			or bool(gs.MAIN_item_grabbing_in_progress):
		return false
	if not bool(p.has_turn) or int(p.health_current) <= 0 or bool(p.is_being_revived):
		atascado[int(p.socket_number)] = 0.0
		return false
	# Durante la animacion de un objeto el reloj se para. Pero si el jugador
	# esta eligiendo algo (adrenalina, inhibidor, objetivo de la escopeta), corre.
	var s := int(p.socket_number)
	# La animacion de coger la escopeta no gasta reloj.
	if bool(p.is_holding_shotgun):
		escopeta_t[s] = float(escopeta_t.get(s, 0.0)) + delta
		if float(escopeta_t[s]) < SEGUNDOS_COGER_ESCOPETA:
			return false
	else:
		escopeta_t.erase(s)
	if bool(p.is_interacting_with_item) and not bool(p.is_on_secondary_interaction):
		atascado[s] = float(atascado.get(s, 0.0)) + delta
		return float(atascado[s]) >= SEGUNDOS_FAILSAFE_ANIMACION
	atascado[s] = 0.0
	if float(gracia_restante.get(s, 0.0)) > 0.0:
		gracia_restante[s] = float(gracia_restante[s]) - delta
		return false
	return true


func _penalizar(p: Node) -> void:
	var s := int(p.socket_number)
	# Bloquea en el anfitrion cualquier accion que llegue tarde de este jugador.
	p.has_turn = false

	var vida_tras := maxi(0, int(p.health_current) - cfg_vidas)
	var vivos := 0
	var ganador := -1
	for q in _propiedades():
		var h := int(q.health_current)
		if q == p:
			h = vida_tras
		if h > 0:
			vivos += 1
			ganador = int(q.socket_number)
	var final_de_ronda := vivos <= 1

	id_evento += 1
	evento = {"id": id_evento, "socket": s, "dano": cfg_vidas, "final": final_de_ronda}
	print("[reloj_turnos] ", p.user_name, " se quedo sin tiempo. Vidas: ",
		p.health_current, " -> ", vida_tras, ". Fin de ronda: ", final_de_ronda)

	# Primero se aplica aqui (el anfitrion), despues se publica para los demas.
	evento_aplicado = id_evento
	_aplicar_evento(evento)
	publicar_ya = true

	if not final_de_ronda:
		# Pasar el turno con el mecanismo oficial del juego.
		var tipo := "turn"
		var acaba_turno := false
		if bool(p.is_holding_shotgun):
			tipo = "shotgun target selection"
		elif bool(p.is_stealing_item):
			tipo = "adrenaline"
			acaba_turno = true
		elif bool(p.is_viewing_jammer):
			tipo = "jammer"
			acaba_turno = true
		# El orden de las dos primeras claves importa: el juego enruta por ellas.
		var paquete := {
			"packet category": "MP_UserInstanceProperties",
			"packet alias": "timeout exceeded",
			"sent_from": "host",
			"packet id": 30,
			"timeout_type": tipo,
			"ending_turn_after_timeout": acaba_turno,
			"socket_number": s,
			"next_turn_socket": gs.round_manager.GetNextTurn_Socket(s),
		}
		gs.packets.send_p2p_packet(0, paquete)
		gs.packets.PipeData(paquete)
	elif ganador >= 0:
		_terminar_ronda(s, ganador)


func _terminar_ronda(socket_perdedor: int, socket_ganador: int) -> void:
	await get_tree().create_timer(SEGUNDOS_ANTES_DE_VICTORIA, false).timeout
	if gs == null or not is_instance_valid(gs):
		return
	# Mismo paquete que manda el juego cuando alguien gana con un disparo.
	gs.round_manager.UserEndTurn_Packet(socket_perdedor, true, false, socket_ganador)


func _publicar(gsteam: Node) -> void:
	t_publicar = SEGUNDOS_ENTRE_PUBLICACIONES
	publicar_ya = false
	var relojes := {}
	for s in bolsa.keys():
		relojes[str(s)] = [snappedf(bolsa[s], 0.01), en_prorroga[s], snappedf(restante_turno[s], 0.01)]
	var d := {
		"v": 1,
		"activado": cfg_activado,
		"partida": id_partida,
		"corre": socket_corriendo,
		"prorroga": cfg_prorroga,
		"relojes": relojes,
		"evento": evento,
	}
	var texto := JSON.stringify(d)
	if texto != ultimo_texto_lobby:
		steam.setLobbyData(int(gsteam.LOBBY_ID), CLAVE_LOBBY, texto)
		ultimo_texto_lobby = texto
	partida_vista = id_partida
	datos = d
	ms_datos = Time.get_ticks_msec()


# =============================================================================
#  Resto de jugadores: leen el estado que publica el anfitrion
# =============================================================================
func _leer_lobby(gsteam: Node) -> void:
	var texto := str(steam.getLobbyData(int(gsteam.LOBBY_ID), CLAVE_LOBBY))
	if texto == "" or texto == ultimo_texto_lobby:
		return
	ultimo_texto_lobby = texto
	var d = JSON.parse_string(texto)
	if typeof(d) != TYPE_DICTIONARY or int(d.get("v", 0)) != 1:
		return
	var ev: Dictionary = d.get("evento", {})
	var id_ev := int(ev.get("id", 0))
	if int(d.get("partida", -1)) != partida_vista:
		# Datos de otra partida (o los primeros que vemos): no aplicar nada antiguo.
		partida_vista = int(d.get("partida", -1))
		evento_aplicado = id_ev
	elif id_ev > evento_aplicado:
		evento_aplicado = id_ev
		_aplicar_evento(ev)
	datos = d
	ms_datos = Time.get_ticks_msec()


func _aplicar_evento(ev: Dictionary) -> void:
	var p: Node = _prop(int(ev.get("socket", -1)))
	if p == null:
		return
	var dano := int(ev.get("dano", 1))
	p.health_current = maxi(0, int(p.health_current) - dano)
	p.is_interacting_with_item = false
	# Si habia serrado la escopeta, vuelve a su estado normal para el siguiente.
	if bool(gs.MAIN_barrel_sawed_off) and p.shotgun != null:
		p.shotgun.ShotgunBarrel_Grow()
	p.death.DeathRequest("self")
	if bool(ev.get("final", false)):
		p.shotgun.CheckIfFinalShot()
		p.ResetLastAliveProperty()
	_mostrar_aviso("%s SE QUEDÓ SIN TIEMPO  (-%d)" % [str(p.user_name).to_upper(), dano])
# =============================================================================
#  Interfaz con el estilo del juego (texto de terminal, fuente "fake receipt")
#  en el amarillo de APG para distinguir lo del mod de lo del juego.
#  Solo existe dentro del multijugador:
#   - Lobby: una fila mas en la columna de opciones ("RELOJ DE TURNOS: ...")
#     que abre la pantalla del mod, y una fila a la derecha si hay actualizacion.
#   - Partida: una fila mas en el menu de pausa (debajo de DESCONECTAR).
# =============================================================================
const AMARILLO := Color(1.0, 0.835, 0.329)       # #FFD554, el amarillo de APG
const ROJO_URGENTE := Color(1.0, 0.33, 0.27)
const RUTA_FUENTE := "res://fonts/fake receipt.otf"
const RUTA_FUENTE_SIMBOLOS := "res://fonts/fonts language/RobotoSlab-Medium_cyrillic.ttf"
const RUTA_TEMA_BOTON := "res://misc/button_theme1.tres"
const RUTA_TEX_CAJA := "res://multiplayer/textures/green1.png"
const RUTA_TEX_MARCA := "res://multiplayer/misc/mp_icon checkmark.png"
const NOMBRES_MODO := {"Relampago": "RELÁMPAGO", "Recomendado": "RECOMENDADO", "Holgado": "HOLGADO"}
const NOMBRES_PUNTERO_UI := ["SIEMPRE VISIBLE", "PUNTITO", "COMO EL JUEGO"]
const NOMBRES_ACTUALIZACION_UI := ["AUTOMÁTICAS", "PREGUNTAR ANTES", "DESACTIVADAS"]
# Medidas del juego (sacadas de sus escenas, pantalla de 960x540).
const ESCALA_FILA_LOBBY := Vector2(0.298967, 0.46341)      # INVITAR AMIGOS, COPIAR EL ID...
const ESCALA_TITULO := Vector2(0.504347, 0.83018)          # NUMERO DE RONDAS
const ESCALA_FILA := Vector2(0.414424, 0.682162)           # SALTAR INTRODUCCION
const ESCALA_SECCION := Vector2(0.418573, 0.682162)        # DISTRIBUCION DE OBJETOS
const ESCALA_NOTA := Vector2(0.287467, 0.488481)           # (MAX. POR JUGADOR, ...)
const ESCALA_ACCION := Vector2(0.353604, 0.600272)         # RESTABLECER VALORES...
const ESCALA_CONSOLA := Vector2(0.294825, 0.473568)        # consola de ajustes de la derecha
const ESCALA_CAJA := 1.55971
const ESCALA_RELOJ := Vector2(0.30, 0.46)
const SEPARACION_FILAS_LOBBY := 21.0

var capa: CanvasLayer
var aviso: Label
var t_aviso := 0.0
var puntito: Control          # punto donde esta el raton cuando el juego oculta el puntero
var relojes_ui: Array = []    # etiquetas de los relojes durante la partida

var fuente: Font = null
var fuente_simbolos: Font = null
var tema_boton: Theme = null
var tex_caja: Texture2D = null
var tex_marca: Texture2D = null
var tex_icono_reloj: Texture2D = null

var pantalla: Control = null      # pantalla de ajustes del mod (dentro del lobby o del menu de pausa)
var w := {}                       # piezas de la pantalla que se refrescan
var fila_lobby: Label = null      # "RELOJ DE TURNOS: ..." en la columna del lobby
var fila_act_lobby: Label = null  # "ACTUALIZAR EL MOD A ..." a la derecha del lobby
var fila_pausa: Label = null      # "RELOJ DE TURNOS" en el menu de pausa de la partida
var menu_pausa: Control = null    # "main ui/in game lobby ui" de la partida
var raiz_ui_escena: Node = null   # escena donde se montaron las filas
var repetir_accion := Callable()
var repetir_t := 0.0


func _crear_interfaz() -> void:
	_cargar_recursos()
	capa = CanvasLayer.new()
	capa.layer = 100
	add_child(capa)

	puntito = Control.new()
	puntito.size = Vector2(10, 10)
	puntito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puntito.visible = false
	puntito.draw.connect(func():
		puntito.draw_circle(Vector2(5, 5), 3.5, Color(0, 0, 0, 0.55))
		puntito.draw_circle(Vector2(5, 5), 2.2, Color(1, 1, 1, 0.9)))
	capa.add_child(puntito)

	aviso = _etiqueta(capa, "", Vector2(0, 150), ESCALA_SECCION, 39, 0)
	aviso.size = Vector2(960.0 / ESCALA_SECCION.x, 60)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contorno_oscuro(aviso, 12)
	aviso.visible = false


func _cargar_recursos() -> void:
	fuente = load(RUTA_FUENTE) if ResourceLoader.exists(RUTA_FUENTE) else null
	fuente_simbolos = load(RUTA_FUENTE_SIMBOLOS) if ResourceLoader.exists(RUTA_FUENTE_SIMBOLOS) else null
	tema_boton = load(RUTA_TEMA_BOTON) if ResourceLoader.exists(RUTA_TEMA_BOTON) else null
	tex_caja = _amarillear(load(RUTA_TEX_CAJA) if ResourceLoader.exists(RUTA_TEX_CAJA) else null, 3)
	tex_marca = _amarillear(load(RUTA_TEX_MARCA) if ResourceLoader.exists(RUTA_TEX_MARCA) else null, 0)
	tex_icono_reloj = _crear_icono_reloj()


# Recolorea una textura del juego (verde o blanca) al amarillo, conservando su forma.
func _amarillear(tex: Texture2D, tam_si_falta: int) -> Texture2D:
	var img: Image = tex.get_image() if tex != null else null
	if img == null:
		if tam_si_falta <= 0:
			return null
		img = Image.create(tam_si_falta, tam_si_falta, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
	else:
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var v := maxf(c.r, maxf(c.g, c.b))
			img.set_pixel(x, y, Color(AMARILLO.r * v, AMARILLO.g * v, AMARILLO.b * v, c.a))
	return ImageTexture.create_from_image(img)


# Icono de reloj con el mismo trazo que los iconos del lobby (persona, documento...).
func _crear_icono_reloj() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var centro := Vector2(64, 66)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(centro)
			var a := 0.0
			if absf(d - 45.0) <= 8.0:
				a = 1.0
			# manecillas: hacia las 12 y hacia las 3
			if absf(p.x - centro.x) <= 7.5 and p.y <= centro.y + 7.5 and p.y >= centro.y - 28.0:
				a = 1.0
			if absf(p.y - centro.y) <= 7.5 and p.x >= centro.x - 7.5 and p.x <= centro.x + 22.0:
				a = 1.0
			# boton de arriba
			if absf(p.x - centro.x) <= 10.0 and p.y >= 2.0 and p.y <= 13.0:
				a = 1.0
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)


func _etiqueta(padre: Node, texto: String, pos: Vector2, escala: Vector2, tam: int, borde: int) -> Label:
	var l := Label.new()
	l.auto_translate = false
	l.text = texto
	l.position = pos
	l.scale = escala
	if fuente != null:
		l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", AMARILLO)
	if borde > 0:
		l.add_theme_color_override("font_outline_color", AMARILLO)
		l.add_theme_constant_override("outline_size", borde)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


func _contorno_oscuro(l: Label, grosor: int) -> void:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", grosor)


# Hace pulsable un elemento como los botones del juego: al pasar el raton se
# queda a media opacidad, suena y cambia el puntero.
func _pulsable(elemento: Control, accion: Callable, repetir := false, ajuste := Rect2()) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	if tema_boton != null:
		b.theme = tema_boton
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.offset_left = ajuste.position.x
	b.offset_top = ajuste.position.y
	b.offset_right = ajuste.size.x
	b.offset_bottom = ajuste.size.y
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if repetir:
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		elemento.modulate.a = 0.5
		_sonido("hover")
		_puntero_juego("hover"))
	b.mouse_exited.connect(func():
		elemento.modulate.a = 1.0 if not b.disabled else elemento.modulate.a
		if repetir:
			repetir_accion = Callable()
		_puntero_juego("point"))
	b.pressed.connect(func():
		_sonido("press")
		accion.call())
	if repetir:
		b.button_down.connect(func():
			repetir_accion = accion
			repetir_t = -0.3)
		b.button_up.connect(func(): repetir_accion = Callable())
	elemento.add_child(b)
	return b


func _sonido(cual: String) -> void:
	var esc := get_tree().current_scene
	if esc == null:
		return
	var sp = null
	if esc.has_node("speaker_" + cual):
		sp = esc.get_node("speaker_" + cual)
	else:
		var inter := esc.get_node_or_null("standalone managers/interactions/interaction intermediary")
		if inter != null:
			sp = inter.get("speaker_button_" + cual)
	if sp != null and is_instance_valid(sp) and sp.has_method("play"):
		sp.play()


func _puntero_juego(imagen: String) -> void:
	var esc := get_tree().current_scene
	if esc == null:
		return
	var cursor = esc.get_node_or_null("standalone managers/cursor manager")
	if cursor == null:
		var inter := esc.get_node_or_null("standalone managers/interactions/interaction intermediary")
		var props = inter.get("intermed_properties") if inter != null else null
		cursor = props.get("cursor") if props != null else null
	if cursor != null and is_instance_valid(cursor) and cursor.has_method("SetCursorImage"):
		cursor.SetCursorImage(imagen)


# Caja de 13x14 con un simbolo (- + < >) o una marca, como las de PERSONALIZAR.
func _caja(padre: Node, pos: Vector2, simbolo: String, accion: Callable, repetir := false) -> NinePatchRect:
	var c := NinePatchRect.new()
	c.texture = tex_caja
	c.draw_center = false
	c.patch_margin_left = 1
	c.patch_margin_top = 1
	c.patch_margin_right = 1
	c.patch_margin_bottom = 1
	c.position = pos
	c.size = Vector2(13, 14)
	c.scale = Vector2(ESCALA_CAJA, ESCALA_CAJA)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(c)
	if simbolo == "marca":
		var m := TextureRect.new()
		m.texture = tex_marca
		m.position = Vector2(1.28, 1.28)
		m.size = Vector2(47, 47)
		m.scale = Vector2(0.228749, 0.2417)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.name = "marca"
		c.add_child(m)
	else:
		var s := Label.new()
		s.auto_translate = false
		s.text = simbolo
		if fuente_simbolos != null:
			s.add_theme_font_override("font", fuente_simbolos)
		s.add_theme_font_size_override("font_size", 171)
		s.add_theme_color_override("font_color", AMARILLO)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s.size = Vector2(191, 230)
		s.position = Vector2(0, -0.64)
		s.scale = Vector2(0.06707, 0.06572)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(s)
	var b := _pulsable(c, accion, repetir)
	c.set_meta("boton", b)
	return c


func _activar(elemento: Control, activo: bool) -> void:
	if elemento == null:
		return
	var b = elemento.get_meta("boton", null)
	if b != null:
		b.disabled = not activo
		b.mouse_filter = Control.MOUSE_FILTER_STOP if activo else Control.MOUSE_FILTER_IGNORE
	elemento.modulate.a = 1.0 if activo else 0.3


# -----------------------------------------------------------------------------
#  Montaje en las escenas del multijugador
# -----------------------------------------------------------------------------
func _montar_en_escena(esc: Node) -> void:
	fila_lobby = null
	fila_act_lobby = null
	fila_pausa = null
	menu_pausa = null
	pantalla = null
	w = {}
	raiz_ui_escena = esc
	if esc == null:
		return
	var home := esc.get_node_or_null("ui/ui parent main/ui parent_lobby home") as Control
	if home != null:
		_montar_lobby(esc, home)
		return
	var pausa := esc.get_node_or_null("main ui/in game lobby ui") as Control
	if pausa != null:
		_montar_pausa(pausa)
		return
	# Menu principal: el boton MULTIPLAYER en amarillo (la entrada a lo del mod).
	var mp := esc.get_node_or_null("Camera/dialogue UI/menu ui/main screen/button_multiplayer") as Label
	if mp != null:
		mp.add_theme_color_override("font_color", AMARILLO)
	# "APG COMPETITIVE EDITION" encima de la version (abajo a la izquierda), con su misma letra.
	var ver := esc.get_node_or_null("Camera/dialogue UI/menu ui/main screen/version") as Label
	if ver != null and ver.get_parent().get_node_or_null("apg edition") == null:
		var ed := ver.duplicate(0) as Label
		ed.name = "apg edition"
		ed.auto_translate = false
		ed.text = "APG COMPETITIVE EDITION"
		ed.position.y -= 16.0
		ed.modulate = Color(1, 1, 1, 1)
		ed.add_theme_color_override("font_color", AMARILLO)
		ver.get_parent().add_child(ed)


func _montar_lobby(esc: Node, home: Control) -> void:
	# Fila en la columna de opciones (debajo de la ultima visible).
	fila_lobby = _etiqueta(home, "RELOJ DE TURNOS", Vector2(152, 508), ESCALA_FILA_LOBBY, 39, 2)
	fila_lobby.size = Vector2(26, 58)
	fila_lobby.name = "apg reloj de turnos"
	var icono := TextureRect.new()
	icono.texture = tex_icono_reloj
	icono.self_modulate = AMARILLO   # como los iconos del juego (blancos tintados), pero en amarillo
	icono.position = Vector2(-76.9312, 6.47363)
	icono.size = Vector2(128, 128)
	icono.scale = Vector2(0.136076 * 4.0, 0.0909865 * 4.0)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_lobby.add_child(icono)
	_pulsable(fila_lobby, _abrir_menu, false, Rect2(0, 6, 0, 3))

	# Fila a la derecha (encima de ENCUENTRA JUGADORES) para las actualizaciones.
	var der := home.get_node_or_null("Control")
	if der != null:
		fila_act_lobby = _etiqueta(der, "", Vector2(-981, 389), Vector2.ONE, 39, 2)
		fila_act_lobby.layout_direction = Control.LAYOUT_DIRECTION_RTL
		fila_act_lobby.size = Vector2(26, 50)
		fila_act_lobby.pivot_offset = Vector2(541, 0)
		fila_act_lobby.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fila_act_lobby.visible = false
		_pulsable(fila_act_lobby, _pulsar_fila_actualizacion, false, Rect2(-69, 0, 0, 0))

	var padre := esc.get_node_or_null("ui/ui parent main")
	if padre != null:
		pantalla = _construir_pantalla(padre)


func _montar_pausa(pausa: Control) -> void:
	menu_pausa = pausa
	var ref := pausa.get_node_or_null("button disconnect label") as Label
	var pos := Vector2(75, 498)
	var escala := Vector2(0.121631, 0.173907)
	if ref != null:
		pos = ref.position + Vector2(0, 32)
		escala = ref.scale
	fila_pausa = _etiqueta(pausa, "RELOJ DE TURNOS", pos, escala, 166, 0)
	fila_pausa.size = Vector2(112, 204)
	fila_pausa.name = "apg reloj de turnos"
	_pulsable(fila_pausa, _abrir_menu, false, Rect2(0, 35, 0, -31))
	pantalla = _construir_pantalla(pausa)


# Pantalla de ajustes, con la misma composicion que PERSONALIZAR LOS AJUSTES DE LA PARTIDA.
func _construir_pantalla(padre: Node) -> Control:
	var p := Control.new()
	p.name = "apg pantalla reloj de turnos"
	p.position = Vector2.ZERO
	p.size = Vector2(960, 540)
	p.visible = false
	padre.add_child(p)
	var negro := ColorRect.new()
	negro.color = Color(0, 0, 0, 1)
	negro.position = Vector2(-20, -20)
	negro.size = Vector2(1000, 580)
	negro.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(negro)

	# Cabecera: [<][>] MODO
	w["modo_menos"] = _caja(p, Vector2(129, 45), "<", func(): _ciclar_modo(-1))
	w["modo_mas"] = _caja(p, Vector2(154, 45), ">", func(): _ciclar_modo(1))
	w["modo"] = _etiqueta(p, "", Vector2(179, 38), ESCALA_TITULO, 39, 0)
	_etiqueta(p, "RELOJ DE TURNOS  ·  MOD APG", Vector2(131, 72), ESCALA_NOTA, 39, 0)

	var y := 100.0
	w["activado"] = _fila_casilla(p, y, "activado")
	y += 25.0
	for f in [["bolsa", 5.0], ["incremento", 1.0], ["prorroga", 1.0], ["vidas", 1.0], ["gracia", 0.1]]:
		_fila_numero(p, y, f[0], f[1])
		y += 25.0
	w["rellenar"] = _fila_casilla(p, y, "rellenar")

	_etiqueta(p, "PERSONAL", Vector2(130, 276), ESCALA_SECCION, 39, 0)
	_etiqueta(p, "(SOLO EN TU PANTALLA)", Vector2(131, 299), ESCALA_NOTA, 39, 0)
	y = 325.0
	w["mostrar"] = _fila_casilla(p, y, "mostrar")
	y += 23.0
	for campo in ["puntero", "tecla", "actualizaciones"]:
		_fila_ciclo(p, y, campo)
		y += 23.0

	w["preset"] = _accion(p, 425, "APLICAR EL PRESET COMPETITIVO A LA SALA", _aplicar_preset_competitivo)
	w["restaurar"] = _accion(p, 445, "RESTABLECER VALORES PREDETERMINADOS", _restaurar)
	w["buscar"] = _accion(p, 465, "BUSCAR ACTUALIZACIONES", _pulsar_buscar)
	w["volver"] = _accion(p, 492, "VOLVER", _cerrar_menu)

	var consola := _etiqueta(p, "", Vector2(580, 48), ESCALA_CONSOLA, 39, 0)
	consola.size = Vector2(270.0 / ESCALA_CONSOLA.x, 950)
	consola.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	consola.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w["consola"] = consola
	return p


func _fila_casilla(p: Control, y: float, campo: String) -> Dictionary:
	var caja := _caja(p, Vector2(130, y), "marca", func(): _al_cambiar(campo, not _valor_casilla(campo)))
	var l := _etiqueta(p, "", Vector2(155, y - 4), ESCALA_FILA, 33, 1)
	return {"caja": caja, "texto": l}


func _fila_numero(p: Control, y: float, campo: String, paso: float) -> void:
	var menos := _caja(p, Vector2(130, y), "-", func(): _paso_numero(campo, -paso), true)
	var mas := _caja(p, Vector2(155, y), "+", func(): _paso_numero(campo, paso), true)
	var l := _etiqueta(p, "", Vector2(180, y - 4), ESCALA_FILA, 33, 1)
	w[campo] = {"menos": menos, "mas": mas, "texto": l}


func _fila_ciclo(p: Control, y: float, campo: String) -> void:
	var menos := _caja(p, Vector2(130, y), "<", func(): _ciclar(campo, -1))
	var mas := _caja(p, Vector2(155, y), ">", func(): _ciclar(campo, 1))
	var l := _etiqueta(p, "", Vector2(180, y - 4), ESCALA_FILA, 33, 1)
	w[campo] = {"menos": menos, "mas": mas, "texto": l}


func _accion(p: Control, y: float, texto: String, accion: Callable) -> Label:
	var l := _etiqueta(p, texto, Vector2(130, y), ESCALA_ACCION, 33, 1)
	l.size = Vector2(44, 49)
	_pulsable(l, accion, false, Rect2(0, 8, 0, -16))
	return l


# -----------------------------------------------------------------------------
#  Cada fotograma: filas del lobby y del menu de pausa
# -----------------------------------------------------------------------------
func _tick_interfaz(delta: float) -> void:
	if raiz_ui_escena != escena_actual:
		_montar_en_escena(escena_actual)
	if repetir_accion.is_valid():
		repetir_t += delta
		while repetir_t >= 0.06:
			repetir_t -= 0.06
			repetir_accion.call()
	if fila_lobby != null and is_instance_valid(fila_lobby):
		_colocar_fila_lobby()
		fila_lobby.text = _texto_fila_lobby()
	if fila_act_lobby != null and is_instance_valid(fila_act_lobby):
		var texto := ""
		if act_instalada != "":
			texto = "MOD V%s INSTALADO: REINICIA EL JUEGO" % act_instalada
		elif act_descargando:
			texto = "DESCARGANDO LA ACTUALIZACIÓN DEL MOD..."
		elif not act_pendiente.is_empty():
			texto = "ACTUALIZAR EL MOD A V%s" % str(act_pendiente["version"])
		fila_act_lobby.text = texto
		fila_act_lobby.visible = texto != ""
		var b = fila_act_lobby.get_child(0) if fila_act_lobby.get_child_count() > 0 else null
		if b is Button:
			b.disabled = act_instalada != "" or act_descargando
	if fila_pausa != null and is_instance_valid(fila_pausa):
		var desc := menu_pausa.get_node_or_null("button disconnect label") as Control
		fila_pausa.visible = desc == null or desc.visible
		if menu_abierto() and not menu_pausa.is_visible_in_tree():
			_cerrar_menu(false)
	if menu_abierto():
		_refrescar_menu()


# La fila va justo debajo de la ultima opcion visible de la columna del lobby
# (cambia si estas fuera de una sala, eres el anfitrion o un invitado).
func _colocar_fila_lobby() -> void:
	var home := fila_lobby.get_parent()
	var y := 0.0
	for nombre in ["invite friends", "copy lobby id", "search for lobbies", "join with lobby id", "friends only toggle", "player limit toggle"]:
		var n := home.get_node_or_null(nombre) as Control
		if n != null and n.visible:
			y = maxf(y, n.position.y)
	fila_lobby.position.y = (y + SEPARACION_FILAS_LOBBY) if y > 0.0 else 487.0


func _texto_fila_lobby() -> String:
	if en_sala_cache and not soy_anfitrion_cache and ajustes_anfitrion.is_empty():
		return "RELOJ DE TURNOS: ESPERANDO AL ANFITRIÓN"
	var a := ajustes_anfitrion if en_sala_cache else _mis_ajustes()
	if not bool(a.get("activado", true)):
		return "RELOJ DE TURNOS: DESACTIVADO"
	var inc := int(a.get("incremento", 0))
	return "RELOJ DE TURNOS: %s%s · PRÓRROGA %d S" % [
		_formato(float(a.get("bolsa", 30))), (" +%d S" % inc) if inc > 0 else "", int(a.get("prorroga", 5))]


func _pulsar_fila_actualizacion() -> void:
	if not act_pendiente.is_empty() and act_instalada == "" and not act_descargando:
		_descargar_actualizacion()


func _pulsar_buscar() -> void:
	if not act_pendiente.is_empty() and act_instalada == "" and not act_descargando:
		_descargar_actualizacion()
	else:
		_buscar_actualizacion(true)


# -----------------------------------------------------------------------------
#  Avisos y relojes durante la partida
# -----------------------------------------------------------------------------
func _mostrar_aviso(texto: String) -> void:
	if aviso == null:
		return
	aviso.text = texto
	aviso.visible = true
	t_aviso = 4.0


func _formato(seg: float) -> String:
	var t := int(ceil(maxf(0.0, seg)))
	return "%d:%02d" % [t / 60, t % 60]


func _pintar_aviso(delta: float) -> void:
	if t_aviso > 0.0:
		t_aviso -= delta
		if t_aviso <= 0.0:
			aviso.visible = false


func _ocultar_relojes() -> void:
	for l in relojes_ui:
		l.visible = false


func _pintar(delta: float) -> void:
	_pintar_aviso(delta)

	var relojes: Dictionary = datos.get("relojes", {})
	if relojes.is_empty() or not cfg_mostrar_relojes:
		_ocultar_relojes()
		return

	var props := _propiedades()
	# Arriba a la derecha, una linea por jugador, alineadas a la derecha.
	while relojes_ui.size() < props.size():
		var l := _etiqueta(capa, "", Vector2.ZERO, ESCALA_RELOJ, 39, 0)
		l.size = Vector2(2000, 58)
		l.position = Vector2(950.0 - 2000.0 * ESCALA_RELOJ.x, 4.0 + relojes_ui.size() * 22.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_contorno_oscuro(l, 12)
		relojes_ui.append(l)
	for i in range(relojes_ui.size()):
		relojes_ui[i].visible = i < props.size()

	var corre := int(datos.get("corre", -1))
	var prorroga_total := float(datos.get("prorroga", cfg_prorroga))
	var pasado := (Time.get_ticks_msec() - ms_datos) / 1000.0
	var turno_de := int(gs.MAIN_active_current_turn_socket)
	for i in range(props.size()):
		var p: Node = props[i]
		var l: Label = relojes_ui[i]
		var r = relojes.get(str(int(p.socket_number)))
		if r == null:
			l.visible = false
			continue
		var bolsa_s := float(r[0])
		var prorroga := bool(r[1])
		var turno_s := float(r[2])
		var es_turno := int(p.socket_number) == turno_de and int(p.health_current) > 0
		# Entre publicaciones del anfitrion, se descuenta localmente lo que pasa.
		if int(p.socket_number) == corre:
			if prorroga:
				turno_s -= pasado
			else:
				bolsa_s -= pasado
		var reloj: String = _formato(bolsa_s)
		if prorroga:
			# Fuera de su turno se muestra la prorroga completa que tendra.
			reloj = "PRÓRROGA " + _formato(turno_s if es_turno else prorroga_total)
		var marca := "> " if es_turno else ""
		l.text = "%s%s   %s" % [marca, str(p.user_name).to_upper(), reloj]
		var color := Color(AMARILLO.r, AMARILLO.g, AMARILLO.b, 0.6)
		if es_turno:
			color = AMARILLO
			var queda := turno_s if prorroga else bolsa_s
			if prorroga or queda <= 10.0:
				color = ROJO_URGENTE
		if int(p.health_current) <= 0:
			color = Color(0.6, 0.6, 0.6, 0.45)
		l.add_theme_color_override("font_color", color)


# =============================================================================
#  Ajustes: pantalla del mod, fila del lobby y ajustes del anfitrion
# =============================================================================
var en_sala_cache := false
var soy_anfitrion_cache := false


func _mis_ajustes() -> Dictionary:
	return {
		"activado": cfg_activado,
		"bolsa": cfg_bolsa,
		"incremento": cfg_incremento,
		"prorroga": cfg_prorroga,
		"vidas": cfg_vidas,
		"rellenar": cfg_rellenar_cada_ronda,
		"gracia": cfg_gracia,
	}


func _tick_ajustes(delta: float, gsteam: Node, en_sala: bool, soy_anfitrion: bool) -> void:
	var cambio_de_rol := en_sala != en_sala_cache or soy_anfitrion != soy_anfitrion_cache
	en_sala_cache = en_sala
	soy_anfitrion_cache = soy_anfitrion

	t_ajustes -= delta
	if t_ajustes <= 0.0 or cambio_de_rol:
		t_ajustes = 0.5
		if en_sala and soy_anfitrion:
			# El anfitrion publica sus ajustes para que la sala los vea antes de empezar.
			ajustes_anfitrion = _mis_ajustes()
			var texto := JSON.stringify(ajustes_anfitrion)
			if texto != ultimo_texto_ajustes:
				steam.setLobbyData(int(gsteam.LOBBY_ID), CLAVE_LOBBY_AJUSTES, texto)
				ultimo_texto_ajustes = texto
		elif en_sala:
			var texto := str(steam.getLobbyData(int(gsteam.LOBBY_ID), CLAVE_LOBBY_AJUSTES))
			var d = JSON.parse_string(texto) if texto != "" else null
			ajustes_anfitrion = d if typeof(d) == TYPE_DICTIONARY else {}
		else:
			ajustes_anfitrion = _mis_ajustes()
	_tick_interfaz(delta)


func _texto_reglas(a: Dictionary) -> String:
	if a.is_empty():
		return "ESPERANDO LOS AJUSTES DEL ANFITRIÓN..."
	if not bool(a.get("activado", true)):
		return "EL RELOJ ESTÁ DESACTIVADO: SE JUEGA SIN LÍMITE DE TIEMPO."
	var por := "POR RONDA" if bool(a.get("rellenar", true)) else "PARA TODA LA PARTIDA"
	var vidas := int(a.get("vidas", 1))
	var inc := int(a.get("incremento", 0))
	var lineas := ["CADA JUGADOR TIENE %s %s." % [_formato(float(a.get("bolsa", 30))), por]]
	if inc > 0:
		lineas.append("+%d S AL TERMINAR CADA TURNO." % inc)
	lineas.append("SIN BOLSA: %d S POR TURNO." % int(a.get("prorroga", 5)))
	lineas.append("SI SE LE ACABAN, PIERDE %d %s Y PASA EL TURNO." % [vidas, "VIDA" if vidas == 1 else "VIDAS"])
	return "\n".join(lineas)


func _input(event: InputEvent) -> void:
	if desactivado or not escena_activa or pantalla == null or not is_instance_valid(pantalla):
		return
	var tecla: int = TECLAS.get(cfg_tecla, KEY_NONE)
	if tecla != KEY_NONE and event is InputEventKey and event.pressed and not event.echo and event.keycode == tecla:
		get_viewport().set_input_as_handled()
		if menu_abierto():
			_cerrar_menu()
			if abri_pausa and menu_pausa != null and menu_pausa.is_visible_in_tree():
				_alternar_pausa()   # la tecla abrio tambien el menu de pausa: lo cierra igual
		else:
			_abrir_menu()
	elif menu_abierto() and menu_pausa == null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cerrar_menu()


func menu_abierto() -> bool:
	return pantalla != null and is_instance_valid(pantalla) and pantalla.visible


func _abrir_menu() -> void:
	if pantalla == null or not is_instance_valid(pantalla):
		return
	abri_pausa = false
	if menu_pausa != null and not menu_pausa.is_visible_in_tree():
		# En la partida, la pantalla vive dentro del menu de pausa del juego.
		_alternar_pausa()
		if not menu_pausa.is_visible_in_tree():
			return
		abri_pausa = true
	repetir_accion = Callable()
	pantalla.visible = true
	_puntero_juego("point")
	_refrescar_menu()


var abri_pausa := false

func _alternar_pausa() -> void:
	var ui := escena_actual.get_node_or_null("standalone managers/global managers/in game lobby ui")
	if ui != null and ui.has_method("ToggleUI"):
		ui.ToggleUI()


func _cerrar_menu(_con_sonido := true) -> void:
	repetir_accion = Callable()
	if not menu_abierto():
		return
	pantalla.visible = false
	_puntero_juego("point")


func _menu_editable() -> bool:
	return gs == null and (not en_sala_cache or soy_anfitrion_cache)


func _valor_casilla(campo: String) -> bool:
	match campo:
		"activado": return cfg_activado
		"rellenar": return cfg_rellenar_cada_ronda
		"mostrar": return cfg_mostrar_relojes
	return false


func _paso_numero(campo: String, paso: float) -> void:
	match campo:
		"bolsa": _al_cambiar(campo, clampf(cfg_bolsa + paso, 10.0, 1800.0))
		"incremento": _al_cambiar(campo, clampf(cfg_incremento + paso, 0.0, 60.0))
		"prorroga": _al_cambiar(campo, clampf(cfg_prorroga + paso, 3.0, 300.0))
		"vidas": _al_cambiar(campo, clampi(cfg_vidas + int(paso), 1, 6))
		"gracia": _al_cambiar(campo, clampf(cfg_gracia + paso, 0.0, 1.5))


func _ciclar(campo: String, dir: int) -> void:
	match campo:
		"puntero":
			var i := posmod(MODOS_PUNTERO.find(cfg_puntero) + dir, MODOS_PUNTERO.size())
			_al_cambiar(campo, MODOS_PUNTERO[i])
		"tecla":
			var i := posmod(NOMBRES_TECLA.find(cfg_tecla) + dir, NOMBRES_TECLA.size())
			_al_cambiar(campo, NOMBRES_TECLA[i])
		"actualizaciones":
			var i := posmod(MODOS_ACTUALIZACION.find(cfg_actualizaciones) + dir, MODOS_ACTUALIZACION.size())
			_al_cambiar(campo, MODOS_ACTUALIZACION[i])


func _modo_actual(a: Dictionary) -> String:
	for nombre in MODOS.keys():
		var m: Dictionary = MODOS[nombre]
		if is_equal_approx(float(a.get("bolsa", 0)), m["bolsa"]) and is_equal_approx(float(a.get("incremento", 0)), m["incremento"]) \
				and is_equal_approx(float(a.get("prorroga", 0)), m["prorroga"]):
			return nombre
	return ""


func _ciclar_modo(dir: int) -> void:
	var nombres := MODOS.keys()
	var i := nombres.find(_modo_actual(_mis_ajustes()))
	if i < 0:
		i = 0 if dir > 0 else nombres.size() - 1
	else:
		i = posmod(i + dir, nombres.size())
	_aplicar_modo(nombres[i])


func _decimal(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


func _refrescar_menu() -> void:
	if w.is_empty():
		return
	var editable := _menu_editable()
	var a := _mis_ajustes()
	if en_sala_cache and not soy_anfitrion_cache and not ajustes_anfitrion.is_empty():
		a = ajustes_anfitrion
	var modo := _modo_actual(a)
	w["modo"].text = "MODO: " + (NOMBRES_MODO.get(modo, modo) if modo != "" else "PERSONALIZADO")
	_activar(w["modo_menos"], editable)
	_activar(w["modo_mas"], editable)

	w["activado"]["texto"].text = "RELOJ ACTIVADO"
	w["rellenar"]["texto"].text = "RELLENAR LA BOLSA CADA RONDA"
	w["mostrar"]["texto"].text = "MOSTRAR LOS RELOJES"
	for campo in ["activado", "rellenar"]:
		var marca: Control = w[campo]["caja"].get_node("marca")
		marca.visible = bool(a.get(campo, true))
		_activar(w[campo]["caja"], editable)
	w["mostrar"]["caja"].get_node("marca").visible = cfg_mostrar_relojes

	var vidas := int(a.get("vidas", 1))
	w["bolsa"]["texto"].text = "BOLSA DE TIEMPO: " + _formato(float(a.get("bolsa", 30)))
	w["incremento"]["texto"].text = "INCREMENTO POR TURNO: +%d S" % int(a.get("incremento", 0))
	w["prorroga"]["texto"].text = "PRÓRROGA SIN BOLSA: %d S" % int(a.get("prorroga", 5))
	w["vidas"]["texto"].text = "SI SE ACABA: -%d %s" % [vidas, "VIDA" if vidas == 1 else "VIDAS"]
	w["gracia"]["texto"].text = "GRACIA AL TOMAR EL CONTROL: %s S" % _decimal(float(a.get("gracia", 0.5)))
	for campo in ["bolsa", "incremento", "prorroga", "vidas", "gracia"]:
		_activar(w[campo]["menos"], editable)
		_activar(w[campo]["mas"], editable)

	w["puntero"]["texto"].text = "PUNTERO OCULTO: " + NOMBRES_PUNTERO_UI[maxi(0, MODOS_PUNTERO.find(cfg_puntero))]
	w["tecla"]["texto"].text = "TECLA DE ESTA PANTALLA: " + ("NINGUNA" if cfg_tecla == "Ninguna" else cfg_tecla)
	w["actualizaciones"]["texto"].text = "ACTUALIZACIONES: " + NOMBRES_ACTUALIZACION_UI[maxi(0, MODOS_ACTUALIZACION.find(cfg_actualizaciones))]

	_activar(w["preset"], _puede_aplicar_preset())
	_activar(w["restaurar"], editable)
	var espera := _espera_api()
	var hay_nueva := not act_pendiente.is_empty() and act_instalada == "" and not act_descargando
	if hay_nueva:
		w["buscar"].text = "INSTALAR LA VERSIÓN %s DEL MOD" % str(act_pendiente["version"])
	elif act_buscando:
		w["buscar"].text = "BUSCANDO ACTUALIZACIONES..."
	elif espera > 0 and espera < 3600:
		w["buscar"].text = "BUSCAR ACTUALIZACIONES (%d S)" % espera
	elif espera > 0:
		w["buscar"].text = "BUSCAR ACTUALIZACIONES MÁS TARDE"
	else:
		w["buscar"].text = "BUSCAR ACTUALIZACIONES"
	_activar(w["buscar"], hay_nueva or (not act_buscando and not act_descargando and act_instalada == "" and espera == 0))
	w["volver"].text = "VOLVER" if cfg_tecla == "Ninguna" else "VOLVER  (%s)" % cfg_tecla

	var estado := ""
	if gs != null:
		estado = "PARTIDA EN CURSO: LOS AJUSTES DE LA PARTIDA ESTÁN BLOQUEADOS."
	elif en_sala_cache and soy_anfitrion_cache:
		estado = "ERES EL ANFITRIÓN: ESTOS AJUSTES VALEN PARA TODA LA SALA."
	elif en_sala_cache:
		estado = "AJUSTES DEL ANFITRIÓN. TÚ SOLO CAMBIAS LOS PERSONALES."
	else:
		estado = "SE USARÁN CUANDO SEAS EL ANFITRIÓN DE UNA SALA."
	var preset := "PRESET COMPETITIVO: VIDAS 3/4/5, OBJETOS 0/2/3 POR CARGA, SIERRA 1, ADRENALINA 2, INVERSOR 2."
	if gs == null and not _puede_aplicar_preset():
		preset += "\n" + ("CREA UNA SALA PARA APLICARLO." if not en_sala_cache else "SOLO LO PUEDE APLICAR EL ANFITRIÓN.")
	w["consola"].text = "%s\n\n%s\n\n%s\n\nMOD V%s: %s" % [estado, _texto_reglas(a), preset, VERSION_MOD, act_estado.to_upper()]


func _al_cambiar(campo: String, valor) -> void:
	if not _menu_editable() and campo != "mostrar" and campo != "puntero" and campo != "tecla" and campo != "actualizaciones":
		return
	match campo:
		"activado": cfg_activado = bool(valor)
		"bolsa": cfg_bolsa = float(valor)
		"incremento": cfg_incremento = float(valor)
		"prorroga": cfg_prorroga = float(valor)
		"vidas": cfg_vidas = int(valor)
		"rellenar": cfg_rellenar_cada_ronda = bool(valor)
		"mostrar": cfg_mostrar_relojes = bool(valor)
		"puntero": cfg_puntero = str(valor)
		"actualizaciones":
			cfg_actualizaciones = str(valor)
			if cfg_actualizaciones == "automaticas" and not act_pendiente.is_empty():
				_descargar_actualizacion()
		"tecla": cfg_tecla = str(valor)
		"gracia": cfg_gracia = snappedf(float(valor), 0.1)
	_guardar_config()
	_refrescar_menu()


func _aplicar_modo(nombre: String) -> void:
	if not _menu_editable():
		return
	var m: Dictionary = MODOS[nombre]
	cfg_bolsa = m["bolsa"]
	cfg_incremento = m["incremento"]
	cfg_prorroga = m["prorroga"]
	_guardar_config()
	_refrescar_menu()


func _puede_aplicar_preset() -> bool:
	return gs == null and personalizacion != null and en_sala_cache and soy_anfitrion_cache


# Hace lo mismo que el boton "SAVE CHANGES AND RETURN" del juego: guarda la
# personalizacion y llama a la funcion del juego que la activa y avisa a la sala.
func _aplicar_preset_competitivo() -> void:
	if not _puede_aplicar_preset():
		return
	var gv := get_node_or_null("/root/GlobalVariables")
	var base: Dictionary = personalizacion.get("default_customization_dictionary").duplicate(true)
	var actual: Dictionary = gv.get("stashed_match_customization_dictionary")
	base["skipping_intro"] = bool(actual.get("skipping_intro", false)) if not actual.is_empty() else false
	base["number_of_rounds"] = 3
	for ronda in base["round_property_array"]:
		var i := clampi(int(ronda["round_index"]), 0, 2)
		ronda["starting_health"] = PRESET_VIDAS[i]
		for carga in ronda["shell_load_properties"]:
			carga["number_of_items"] = PRESET_OBJETOS_POR_CARGA[i]
		for objeto in ronda["item_properties"]:
			var id := int(objeto["item_id"])
			if PRESET_LIMITES.has(id):
				objeto["max_per_player"] = PRESET_LIMITES[id]
	gv.stashed_match_customization_dictionary = base
	personalizacion.CheckMatchCustomizationDifferences()
	# Si la pantalla de personalizacion esta abierta, que muestre el preset.
	personalizacion.set("active_customization_dictionary", base.duplicate(true))
	personalizacion.CustomizationDictionary_SetUI(base)
	print("[reloj_turnos] Preset competitivo aplicado a la sala.")
	_cerrar_menu()
	_mostrar_aviso("PRESET COMPETITIVO APLICADO A LA SALA")


func _restaurar() -> void:
	if not _menu_editable():
		return
	cfg_activado = POR_DEFECTO["activado"]
	cfg_bolsa = POR_DEFECTO["bolsa"]
	cfg_incremento = POR_DEFECTO["incremento"]
	cfg_prorroga = POR_DEFECTO["prorroga"]
	cfg_vidas = POR_DEFECTO["vidas"]
	cfg_rellenar_cada_ronda = POR_DEFECTO["rellenar"]
	cfg_gracia = POR_DEFECTO["gracia"]
	_guardar_config()
	_refrescar_menu()


