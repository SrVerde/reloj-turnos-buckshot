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
#  Ajustes: pulsa F8 en el menu principal o en el lobby. El anfitrion decide
#  los de la partida (y la sala los ve abajo a la izquierda antes de empezar);
#  cada uno puede ocultar los relojes en su pantalla. Se guardan en
#  reloj_turnos.cfg. Durante la partida estan bloqueados.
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
const VERSION_MOD := "1.7.2"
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

# --- Interfaz ---
var capa: CanvasLayer
var caja: VBoxContainer
var aviso: Label
var t_aviso := 0.0
var puntito: Control         # punto donde esta el raton cuando el juego oculta el puntero
var barra: HBoxContainer     # boton "Reloj de turnos" + reglas, abajo a la izquierda
var btn_abrir: Button
var btn_act: Button
var lbl_act: Label
var opt_act: OptionButton
var lbl_estado_act: Label
var btn_buscar: Button
var btn_cerrar: Button
var opt_tecla: OptionButton
var pista: Label             # linea con las reglas, abajo a la izquierda en el lobby
var fondo: ColorRect         # menu de ajustes (F8)
var estado_menu: Label
var chk_activado: CheckBox
var spin_bolsa: SpinBox
var lbl_bolsa_min: Label
var spin_prorroga: SpinBox
var spin_incremento: SpinBox
var botones_modo: Array = []
var spin_vidas: SpinBox
var chk_rellenar: CheckBox
var chk_mostrar: CheckBox
var opt_puntero: OptionButton
var btn_preset: Button
var lbl_preset: Label
var spin_gracia: SpinBox
var btn_restaurar: Button
var refrescando_menu := false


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
		act_estado = "Busqueda automatica desactivada."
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
		act_estado = "No se pudo comprobar (sin conexion?)."
		print("[reloj_turnos] Actualizaciones: error de red ", resultado, "/", codigo)
		return
	var m = JSON.parse_string(cuerpo.get_string_from_utf8())
	if typeof(m) != TYPE_DICTIONARY or not m.has_all(["version", "url", "sha256", "firma"]):
		act_estado = "Respuesta de actualizacion no valida."
		return
	var version := str(m["version"])
	if not _version_mayor(version, VERSION_MOD):
		act_estado = "al dia."
		return
	if not _firma_valida(version, str(m["sha256"]), str(m["firma"])) \
			or not str(m["url"]).begins_with(PREFIJO_DESCARGAS):
		act_estado = "Se ignoro una actualizacion con firma NO valida."
		print("[reloj_turnos] AVISO: manifiesto de actualizacion con firma no valida. Ignorado.")
		return
	act_pendiente = m
	print("[reloj_turnos] Hay una version nueva firmada: ", version)
	if cfg_actualizaciones == "automaticas":
		_descargar_actualizacion()
	else:
		act_estado = "hay una version nueva: %s." % version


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
	act_estado = "Descargando la version %s..." % str(act_pendiente["version"])
	var http := HTTPRequest.new()
	http.timeout = 30.0
	add_child(http)
	http.request_completed.connect(func(resultado, codigo, _cab, cuerpo):
		http.queue_free()
		_al_recibir_archivo(resultado, codigo, cuerpo))
	if http.request(str(act_pendiente["url"])) != OK:
		act_descargando = false
		act_estado = "No se pudo descargar la actualizacion."


func _al_recibir_archivo(resultado: int, codigo: int, cuerpo: PackedByteArray) -> void:
	act_descargando = false
	var version := str(act_pendiente["version"])
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or cuerpo.is_empty():
		act_estado = "Fallo la descarga de la version %s." % version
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
		act_estado = "No se pudo escribir la actualizacion (permisos de la carpeta?)."
		return
	f.store_buffer(cuerpo)
	f.close()
	act_instalada = version
	act_estado = "Version %s instalada. Reinicia el juego para usarla." % version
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
	_cerrar_menu()
	puntero_forzado = false
	if puntito != null:
		puntito.visible = false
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
		caja.visible = false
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
	if gs != null and not fondo.visible:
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
	_mostrar_aviso("%s SE QUEDO SIN TIEMPO  (-%d)" % [str(p.user_name).to_upper(), dano])


# =============================================================================
#  Interfaz: relojes arriba a la derecha y aviso al centro
# =============================================================================
func _crear_interfaz() -> void:
	capa = CanvasLayer.new()
	capa.layer = 100
	add_child(capa)

	caja = VBoxContainer.new()
	caja.anchor_left = 1.0
	caja.anchor_right = 1.0
	caja.offset_left = -240.0
	caja.offset_right = -10.0
	caja.offset_top = 8.0
	caja.alignment = BoxContainer.ALIGNMENT_BEGIN
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.visible = false
	capa.add_child(caja)

	barra = HBoxContainer.new()
	barra.anchor_top = 1.0
	barra.anchor_bottom = 1.0
	barra.offset_left = 8.0
	barra.offset_top = -28.0
	barra.offset_bottom = -6.0
	barra.add_theme_constant_override("separation", 8)
	barra.visible = false
	capa.add_child(barra)
	btn_abrir = _boton("RELOJ DE TURNOS")
	btn_abrir.custom_minimum_size = Vector2(0, 20)
	btn_abrir.add_theme_font_size_override("font_size", 10)
	btn_abrir.focus_mode = Control.FOCUS_NONE
	for estado in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.1, 0.02, 0.02, 0.85) if estado != "hover" else Color(0.35, 0.06, 0.05, 0.95)
		st.border_color = Color(0.85, 0.2, 0.15)
		st.set_border_width_all(1)
		st.set_corner_radius_all(2)
		st.content_margin_left = 6
		st.content_margin_right = 6
		btn_abrir.add_theme_stylebox_override(estado, st)
	btn_abrir.pressed.connect(_abrir_menu)
	barra.add_child(btn_abrir)
	btn_act = _boton("ACTUALIZAR")
	btn_act.custom_minimum_size = Vector2(0, 20)
	btn_act.add_theme_font_size_override("font_size", 10)
	btn_act.add_theme_color_override("font_color", Color(0.5, 1.0, 0.55))
	btn_act.pressed.connect(_descargar_actualizacion)
	btn_act.visible = false
	barra.add_child(btn_act)
	lbl_act = Label.new()
	_estilo(lbl_act, 10, Color(0.5, 1.0, 0.55))
	lbl_act.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_act.visible = false
	barra.add_child(lbl_act)
	pista = Label.new()
	_estilo(pista, 10, Color(1, 1, 1, 0.85))
	pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barra.add_child(pista)

	puntito = Control.new()
	puntito.size = Vector2(10, 10)
	puntito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puntito.visible = false
	puntito.draw.connect(func():
		puntito.draw_circle(Vector2(5, 5), 3.5, Color(0, 0, 0, 0.55))
		puntito.draw_circle(Vector2(5, 5), 2.2, Color(1, 1, 1, 0.9)))
	capa.add_child(puntito)

	_crear_menu()

	aviso = Label.new()
	aviso.anchor_left = 0.0
	aviso.anchor_right = 1.0
	aviso.anchor_top = 0.3
	aviso.anchor_bottom = 0.3
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo(aviso, 20, Color(1.0, 0.35, 0.3))
	aviso.visible = false
	capa.add_child(aviso)


func _estilo(l: Label, tam: int, color: Color) -> void:
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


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


func _pintar(delta: float) -> void:
	_pintar_aviso(delta)

	var relojes: Dictionary = datos.get("relojes", {})
	if relojes.is_empty() or not cfg_mostrar_relojes:
		caja.visible = false
		return
	caja.visible = true

	var props := _propiedades()
	while caja.get_child_count() < props.size():
		var l := Label.new()
		_estilo(l, 13, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		caja.add_child(l)
	for i in range(caja.get_child_count()):
		caja.get_child(i).visible = i < props.size()

	var corre := int(datos.get("corre", -1))
	var prorroga_total := float(datos.get("prorroga", cfg_prorroga))
	var pasado := (Time.get_ticks_msec() - ms_datos) / 1000.0
	var turno_de := int(gs.MAIN_active_current_turn_socket)
	for i in range(props.size()):
		var p: Node = props[i]
		var l: Label = caja.get_child(i)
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
			reloj = "PRORROGA " + _formato(turno_s if es_turno else prorroga_total)
		var marca := "> " if es_turno else ""
		l.text = "%s%s   %s" % [marca, str(p.user_name), reloj]
		var color := Color(1, 1, 1, 0.75)
		if es_turno:
			color = Color.WHITE
			var queda := turno_s if prorroga else bolsa_s
			if prorroga or queda <= 10.0:
				color = Color(1.0, 0.35, 0.3)
		if int(p.health_current) <= 0:
			color = Color(0.6, 0.6, 0.6, 0.5)
		l.add_theme_color_override("font_color", color)


# =============================================================================
#  Ajustes: menu con F8, linea de reglas en el lobby y ajustes del anfitrion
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
		if fondo.visible:
			_refrescar_menu()

	# Abajo a la izquierda: boton para abrir el mod (menu principal y lobby)
	# y, en el lobby, la linea con las reglas del anfitrion.
	barra.visible = gs == null and not fondo.visible and (lobby != null or menu_principal != null)
	btn_act.visible = barra.visible and not act_pendiente.is_empty() and act_instalada == "" and not act_descargando
	if btn_act.visible:
		btn_act.text = "ACTUALIZAR A v%s" % str(act_pendiente["version"])
	lbl_act.visible = barra.visible and (act_instalada != "" or act_descargando)
	if lbl_act.visible:
		lbl_act.text = ("v%s instalada: reinicia el juego" % act_instalada) if act_instalada != "" else "Descargando..."
	pista.visible = barra.visible and lobby != null and en_sala
	if pista.visible:
		pista.text = _texto_reglas(ajustes_anfitrion)


func _texto_reglas(a: Dictionary) -> String:
	if a.is_empty():
		return "esperando los ajustes del anfitrion"
	if not bool(a.get("activado", true)):
		return "desactivado por el anfitrion"
	var por := "por ronda" if bool(a.get("rellenar", true)) else "por partida"
	var vidas := int(a.get("vidas", 1))
	var inc := int(a.get("incremento", 0))
	var txt_inc := (" +%d s por turno jugado" % inc) if inc > 0 else ""
	return "%s %s%s; sin bolsa, %d s por turno (-%d %s)" % [
		_formato(float(a.get("bolsa", 30))), por, txt_inc,
		int(a.get("prorroga", 5)), vidas, "vida" if vidas == 1 else "vidas"]


func _input(event: InputEvent) -> void:
	if desactivado or fondo == null or not escena_activa:
		return
	var tecla: int = TECLAS.get(cfg_tecla, KEY_NONE)
	if tecla != KEY_NONE and event is InputEventKey and event.pressed and not event.echo and event.keycode == tecla:
		get_viewport().set_input_as_handled()
		if gs != null:
			_mostrar_aviso("LOS AJUSTES DEL RELOJ SE CAMBIAN EN EL LOBBY")
		elif fondo.visible:
			_cerrar_menu()
		else:
			_abrir_menu()


var modo_raton_previo := Input.MOUSE_MODE_VISIBLE

func _abrir_menu() -> void:
	modo_raton_previo = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	fondo.visible = true
	_refrescar_menu()


func _cerrar_menu() -> void:
	if fondo == null or not fondo.visible:
		return
	fondo.visible = false
	Input.set_mouse_mode(modo_raton_previo)


func _menu_editable() -> bool:
	return gs == null and (not en_sala_cache or soy_anfitrion_cache)


func _refrescar_menu() -> void:
	refrescando_menu = true
	var editable := _menu_editable()
	var a := _mis_ajustes()
	if not editable and en_sala_cache and not soy_anfitrion_cache and not ajustes_anfitrion.is_empty():
		a = ajustes_anfitrion
	chk_activado.button_pressed = bool(a.get("activado", true))
	spin_bolsa.value = float(a.get("bolsa", 30))
	lbl_bolsa_min.text = _formato(spin_bolsa.value)
	spin_incremento.value = float(a.get("incremento", 0))
	spin_prorroga.value = float(a.get("prorroga", 5))
	spin_vidas.value = int(a.get("vidas", 1))
	chk_rellenar.button_pressed = bool(a.get("rellenar", true))
	chk_mostrar.button_pressed = cfg_mostrar_relojes
	opt_puntero.select(maxi(0, MODOS_PUNTERO.find(cfg_puntero)))
	opt_tecla.select(maxi(0, NOMBRES_TECLA.find(cfg_tecla)))
	opt_act.select(maxi(0, MODOS_ACTUALIZACION.find(cfg_actualizaciones)))
	lbl_estado_act.text = "v%s - %s" % [VERSION_MOD, act_estado]
	var espera := _espera_api()
	btn_buscar.disabled = act_buscando or act_descargando or act_instalada != "" or espera > 0
	btn_buscar.text = ("Buscar ahora (%d s)" % espera) if espera > 0 and espera < 3600 else ("Buscar ahora" if espera == 0 else "Buscar mas tarde")
	_actualizar_textos_tecla()
	spin_gracia.value = float(a.get("gracia", 0.5))

	chk_activado.disabled = not editable
	spin_bolsa.editable = editable
	spin_prorroga.editable = editable
	spin_incremento.editable = editable
	spin_gracia.editable = editable
	for b in botones_modo:
		b.disabled = not editable
	spin_vidas.editable = editable
	chk_rellenar.disabled = not editable
	btn_restaurar.disabled = not editable

	btn_preset.disabled = not _puede_aplicar_preset()
	if gs != null:
		lbl_preset.text = "Se aplica en el lobby."
	elif not en_sala_cache:
		lbl_preset.text = "Crea una sala para aplicarlo."
	elif not soy_anfitrion_cache:
		lbl_preset.text = "Solo lo puede aplicar el anfitrion."
	else:
		lbl_preset.text = "Vidas 3/4/5 - objetos 0/2/3 por carga - sierra 1, adrenalina 2, inversor 2"
	if gs != null:
		estado_menu.text = "Partida en curso: los ajustes estan bloqueados."
	elif en_sala_cache and soy_anfitrion_cache:
		estado_menu.text = "Eres el anfitrion: estos ajustes valen para toda la sala."
	elif en_sala_cache:
		estado_menu.text = "Ves los ajustes del anfitrion; tu solo cambias los personales."
		if ajustes_anfitrion.is_empty():
			estado_menu.text = "Esperando los ajustes del anfitrion..."
	else:
		estado_menu.text = "Se usaran cuando seas el anfitrion de una sala."
	refrescando_menu = false


func _al_cambiar(campo: String, valor) -> void:
	if refrescando_menu or (not _menu_editable() and campo != "mostrar" and campo != "puntero" and campo != "tecla" and campo != "actualizaciones"):
		return
	match campo:
		"activado": cfg_activado = bool(valor)
		"bolsa":
			cfg_bolsa = float(valor)
			lbl_bolsa_min.text = _formato(cfg_bolsa)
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
		"tecla":
			cfg_tecla = str(valor)
			_actualizar_textos_tecla()
		"gracia": cfg_gracia = snappedf(float(valor), 0.1)
	_guardar_config()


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


func _crear_menu() -> void:
	# El juego dibuja a 960x540 y lo escala a la pantalla: el menu esta pensado
	# para caber en ese tamano (dos columnas).
	fondo = ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	fondo.visible = false
	capa.add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.add_child(centro)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.07, 0.97)
	sb.border_color = Color(0.75, 0.15, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	centro.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)

	var titulo := Label.new()
	_estilo(titulo, 16, Color(1.0, 0.35, 0.3))
	titulo.text = "RELOJ DE TURNOS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)

	estado_menu = Label.new()
	_estilo(estado_menu, 10, Color(1, 1, 1, 0.75))
	estado_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(estado_menu)
	v.add_child(HSeparator.new())

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)
	var izq := VBoxContainer.new()
	izq.add_theme_constant_override("separation", 3)
	izq.custom_minimum_size = Vector2(400, 0)
	cols.add_child(izq)
	cols.add_child(VSeparator.new())
	var der := VBoxContainer.new()
	der.add_theme_constant_override("separation", 3)
	der.custom_minimum_size = Vector2(330, 0)
	cols.add_child(der)

	# --- Columna izquierda: partida ---
	izq.add_child(_seccion("PARTIDA  (los decide el anfitrion)"))
	chk_activado = _casilla("Reloj activado", "activado")
	izq.add_child(chk_activado)

	var modos := HBoxContainer.new()
	modos.add_theme_constant_override("separation", 6)
	for nombre in MODOS.keys():
		var m: Dictionary = MODOS[nombre]
		var bm := _boton("%s\n%d s + %d s | %d s" % [nombre, m["bolsa"], m["incremento"], m["prorroga"]])
		bm.custom_minimum_size = Vector2(128, 32)
		bm.add_theme_font_size_override("font_size", 10)
		bm.pressed.connect(func(): _aplicar_modo(nombre))
		botones_modo.append(bm)
		modos.add_child(bm)
	izq.add_child(modos)

	var fila_bolsa := _fila("Bolsa de tiempo por jugador")
	spin_bolsa = _numero(10, 1800, 5, "s", "bolsa")
	fila_bolsa.add_child(spin_bolsa)
	lbl_bolsa_min = Label.new()
	_estilo(lbl_bolsa_min, 12, Color(1, 1, 1, 0.7))
	lbl_bolsa_min.custom_minimum_size = Vector2(36, 0)
	lbl_bolsa_min.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila_bolsa.add_child(lbl_bolsa_min)
	izq.add_child(fila_bolsa)

	var filas := [
		["Incremento al terminar cada turno", 0, 60, 1, "s", "incremento"],
		["Prorroga por turno (bolsa agotada)", 3, 300, 1, "s", "prorroga"],
		["Vidas que se pierden al agotarla", 1, 6, 1, "", "vidas"],
		["Gracia al recuperar el control", 0, 1.5, 0.1, "s", "gracia"],
	]
	for f in filas:
		var fila := _fila(f[0])
		var sp := _numero(f[1], f[2], f[3], f[4], f[5])
		fila.add_child(sp)
		fila.add_child(_hueco())
		izq.add_child(fila)
		match f[5]:
			"incremento": spin_incremento = sp
			"prorroga": spin_prorroga = sp
			"vidas": spin_vidas = sp
			"gracia": spin_gracia = sp

	chk_rellenar = _casilla("Rellenar la bolsa al empezar cada ronda", "rellenar")
	izq.add_child(chk_rellenar)

	# --- Columna derecha: sala y personal ---
	der.add_child(_seccion("SALA  (personalizacion del juego)"))
	btn_preset = _boton("Aplicar preset competitivo")
	btn_preset.custom_minimum_size = Vector2(0, 24)
	btn_preset.pressed.connect(_aplicar_preset_competitivo)
	der.add_child(btn_preset)
	lbl_preset = Label.new()
	_estilo(lbl_preset, 9, Color(1, 1, 1, 0.6))
	lbl_preset.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_preset.custom_minimum_size = Vector2(330, 0)
	der.add_child(lbl_preset)

	der.add_child(HSeparator.new())
	der.add_child(_seccion("PERSONAL  (solo en tu pantalla)"))
	chk_mostrar = _casilla("Mostrar los relojes", "mostrar")
	der.add_child(chk_mostrar)

	var fila_puntero := _fila("Puntero oculto por el juego")
	opt_puntero = _opciones(NOMBRES_PUNTERO, 150)
	opt_puntero.item_selected.connect(func(i): _al_cambiar("puntero", MODOS_PUNTERO[i]))
	fila_puntero.add_child(opt_puntero)
	der.add_child(fila_puntero)

	var fila_tecla := _fila("Tecla para abrir este menu")
	opt_tecla = _opciones(NOMBRES_TECLA, 90)
	opt_tecla.item_selected.connect(func(i): _al_cambiar("tecla", NOMBRES_TECLA[i]))
	fila_tecla.add_child(opt_tecla)
	der.add_child(fila_tecla)

	var fila_act := _fila("Actualizaciones del mod")
	opt_act = _opciones(NOMBRES_ACTUALIZACION, 120)
	opt_act.item_selected.connect(func(i): _al_cambiar("actualizaciones", MODOS_ACTUALIZACION[i]))
	fila_act.add_child(opt_act)
	der.add_child(fila_act)
	var fila_estado := HBoxContainer.new()
	fila_estado.add_theme_constant_override("separation", 6)
	lbl_estado_act = Label.new()
	_estilo(lbl_estado_act, 9, Color(0.6, 1.0, 0.65, 0.8))
	lbl_estado_act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_estado_act.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fila_estado.add_child(lbl_estado_act)
	btn_buscar = _boton("Buscar ahora")
	btn_buscar.custom_minimum_size = Vector2(110, 20)
	btn_buscar.add_theme_font_size_override("font_size", 10)
	btn_buscar.pressed.connect(func(): _buscar_actualizacion(true))
	fila_estado.add_child(btn_buscar)
	der.add_child(fila_estado)

	var nota := Label.new()
	_estilo(nota, 9, Color(1, 1, 1, 0.5))
	nota.text = "Tambien se abre con el boton RELOJ DE TURNOS\nabajo a la izquierda (menu principal y lobby)."
	der.add_child(nota)

	v.add_child(HSeparator.new())
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	btn_restaurar = _boton("Valores por defecto")
	btn_restaurar.pressed.connect(_restaurar)
	botones.add_child(btn_restaurar)
	btn_cerrar = _boton("Cerrar")
	btn_cerrar.pressed.connect(_cerrar_menu)
	botones.add_child(btn_cerrar)
	v.add_child(botones)
	_actualizar_textos_tecla()


func _actualizar_textos_tecla() -> void:
	if btn_cerrar != null:
		btn_cerrar.text = "Cerrar" if cfg_tecla == "Ninguna" else "Cerrar  (%s)" % cfg_tecla


func _opciones(nombres: Array, ancho: float) -> OptionButton:
	var o := OptionButton.new()
	for n in nombres:
		o.add_item(n)
	o.add_theme_font_size_override("font_size", 11)
	o.get_popup().add_theme_font_size_override("font_size", 11)
	o.custom_minimum_size = Vector2(ancho, 0)
	o.focus_mode = Control.FOCUS_NONE
	return o


func _seccion(texto: String) -> Label:
	var l := Label.new()
	_estilo(l, 10, Color(1.0, 0.55, 0.45))
	l.text = texto
	return l


func _fila(texto: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Label.new()
	_estilo(l, 11, Color.WHITE)
	l.text = texto
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _hueco() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(36, 0)
	return c


func _numero(minimo: float, maximo: float, paso: float, sufijo: String, campo: String) -> SpinBox:
	var sp := SpinBox.new()
	sp.min_value = minimo
	sp.max_value = maximo
	sp.step = paso
	sp.suffix = sufijo
	sp.custom_minimum_size = Vector2(80, 0)
	sp.get_line_edit().add_theme_font_size_override("font_size", 11)
	sp.value_changed.connect(func(valor): _al_cambiar(campo, valor))
	return sp


func _casilla(texto: String, campo: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = texto
	c.add_theme_font_size_override("font_size", 11)
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(valor): _al_cambiar(campo, valor))
	return c


func _boton(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size = Vector2(130, 24)
	b.focus_mode = Control.FOCUS_NONE
	return b
