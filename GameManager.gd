extends Node

signal lobby_settings_changed
signal player_list_updated
signal game_mode_changed(new_mode: GameMode)

enum GameMode {
	CANAVARDAN_KAC,
	SICAK_PATATES,
	OBEZ_DOYURMACA,
	QUIZ_TEKLI,
	QUIZ_COKLU
}

enum PlatformRole {
	TEACHER_BOARD,
	STUDENT_MOBILE
}

const APP_INFO := {
	"name": "GemArena",
	"version": "2.0",
	"developers": "Remzi İrfan BURAK & Gemini",
	"special_thanks": "7/D Sınıfı Test Ekibi",
	"description": "Tüm cihazlarda kurulumsuz, çok oyunculu parti ve sınıf içi etkinlik platformu."
}

var room_code: String = ""
var is_host: bool = false
var max_players: int = 20
var current_mode: GameMode = GameMode.CANAVARDAN_KAC
var current_role: PlatformRole = PlatformRole.TEACHER_BOARD

var players: Dictionary = {}
var active_quiz: Array = [] # Başlangıçta tamamen boş, sadece öğretmen test hazırlarsa dolar

func _ready() -> void:
	_detect_platform_role()

func _detect_platform_role() -> void:
	var os_name := OS.get_name()
	if os_name in ["Android", "iOS"]:
		current_role = PlatformRole.STUDENT_MOBILE
	elif OS.has_feature("web") and DisplayServer.screen_get_size().x < 900:
		current_role = PlatformRole.STUDENT_MOBILE
	else:
		current_role = PlatformRole.TEACHER_BOARD

func is_teacher_device() -> bool:
	return current_role == PlatformRole.TEACHER_BOARD

func set_max_players(new_limit: int) -> void:
	if not is_host:
		return
	max_players = 0 if new_limit <= 0 else clampi(new_limit, 2, 100)
	lobby_settings_changed.emit()

func can_join_room() -> bool:
	return max_players == 0 or players.size() < max_players

func set_game_mode(mode: GameMode) -> void:
	if not is_host:
		return
	current_mode = mode
	game_mode_changed.emit(current_mode)
	lobby_settings_changed.emit()

func generate_room_code() -> String:
	const CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for i in range(6):
		code += CHARS[randi() % CHARS.length()]
	room_code = code
	return code
