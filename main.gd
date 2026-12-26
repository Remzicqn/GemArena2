extends Node2D

const PORT = 8910
const BROADCAST_PORT = 8911
const SAVE_PATH = "user://arena_party_save.cfg"
const MASTER_SFX_VOL = 0.42
const CRYSTAL_MODES = ["ARENA", "ICE", "DARK", "TURBO", "SHOTGUN", "LASERGUN"]

enum BotDifficulty { EASY, NORMAL, HARD }

var peer = ENetMultiplayerPeer.new()
var udp_broadcaster = PacketPeerUDP.new()
var udp_listener = PacketPeerUDP.new()
var listener_bound = false

var session_type = "NET"
var local_player_count = 2
var net_dual_player = false
var max_lobby_players = 24
var bot_difficulty: int = BotDifficulty.NORMAL

var state = "MENU"
var selected_mode = "ARENA"
var active_map_idx = 0
var players = {}
var crystals = []
var bullets = []
var powerups = []
var crates = []
var barrels = []
var tnts = []
var nitros = []
var enemies = []
var lasers = []
var mines = []
var snowballs = []
var foods = []
var ball = {"pos": Vector2(640, 360), "vel": Vector2.ZERO, "owner": -1, "cd": 0.0, "stuck_timer": 0.0}
var flag_pos = Vector2(640, 360)
var flag_carrier = -1

var monster = {
	"pos": Vector2(640, 360),
	"home": Vector2(640, 360),
	"state": "SLEEP",
	"angle": 0.0,
	"radius": 0.0,
	"spin": 0.0
}
var monster_banner_timer = 0.0

var particles = []
var footprints = []
var floating_texts = []
var shockwaves = []

var walls = []
var boost_pads = []

var bomb_timer = 15.0
var last_beep_sec = 99
var king_zone = Vector2(640, 360)
var king_move_timer = 8.0
var king_contested = false
var laser_spawn_timer = 1.8
var mine_spawn_timer = 1.5
var food_spawn_timer = 0.6
var round_timer = 75.0
var wave_num = 1
var wave_spawn_cd = 2.0
var shake_amount = 0.0
var broadcast_timer = 0.0
var global_time = 0.0

var my_id = 1
var my_name = "Oyuncu"
var my_color_idx = 0
var my_skin_idx = 0
var local_skins = [0, 1, 2, 3]
var local_colors = [0, 1, 2, 3]
var shop_edit_slot = 1
var lobby_edit_slot = 1

var my_coins = 150
var my_upgrades = {"max_hp": 0, "speed": 0}
var unlocked_skins = [0]
var unlocked_colors = [0, 1]
var is_host = true
var found_host_ip = ""
var host_local_ips = ""

var palette = [Color.WHITE, Color.CYAN, Color.ORANGE_RED, Color.LIME_GREEN, Color.GOLD, Color.MAGENTA, Color.DEEP_SKY_BLUE, Color.CORAL]
var color_names = ["ORİJİNAL", "TURKUAZ", "ATEŞ KIRMIZI", "NEON YEŞİL", "ALTIN", "MOR", "BUZ MAVİ", "MERCAN"]
var color_prices = [0, 0, 50, 60, 80, 90, 100, 120]

var skins = ["ASKER", "AJAN", "HAYATTA KALAN", "ROBOT", "MAVİ ADAM"]
var skin_prices = [0, 100, 140, 200, 250]

var all_modes = [
	{"id": "ARENA", "name": "1. KRİSTAL ARENASI", "desc": "Elmasları topla, silah kutularını kap ve rakipleri vur!"},
	{"id": "INVASION", "name": "2. ZOMBİ İSTİLASI", "desc": "Dalga dalga gelen zombi ve robot ordusuna karşı hayatta kal!"},
	{"id": "BOMB", "name": "3. BOMBA AKTARMA", "desc": "Elinde bomba olan hızlı koşar! Dokunarak bombayı aktar."},
	{"id": "KING", "name": "4. KRAL TEPESİ", "desc": "Yer değiştiren altın çemberde tek başına kalarak puan kas!"},
	{"id": "LASER", "name": "5. LAZER YAĞMURU", "desc": "Arenayı tarayan ölümcül lazerlerden kaç!"},
	{"id": "SOCCER", "name": "6. FUTBOL ARENA", "desc": "Silah yok! Topu ayağında sür, rakibinden top çal ve şut çekerek gol at!"},
	{"id": "FLAG", "name": "7. BAYRAK KAPMACA", "desc": "Altın bayrağı elinde tutarak puan biriktir! Vurulursan düşer."},
	{"id": "MINES", "name": "8. MAYIN TARLASI", "desc": "Yarı görünmez mayınlara basmadan rakiplerini mayınlara it!"},
	{"id": "ONESHOT", "name": "9. TEK MERMİ", "desc": "Herkesin 1 canı var! Tek isabet doğrudan eler, son kalan kazanır."},
	{"id": "ICE", "name": "10. BUZUL ARENASI", "desc": "Zemin buz tuttu! Karakterler buzda kayarak hareket eder."},
	{"id": "DARK", "name": "11. KARANLIK ARENA", "desc": "Arena zifiri karanlık! Dar fener ışığı ve hafif parlayan rakiplere dikkat et."},
	{"id": "TURBO", "name": "12. TAVUKLARI PİŞİRMİŞEM", "desc": "2X süper hızda kızarmış tavukları kap! Maç sonu efsane final müziği çalar!"},
	{"id": "SHOTGUN", "name": "13. POMPALI ÇILGINLIĞI", "desc": "Herkes sınırsız 3'lü pompalı tüfekle savaşır!"},
	{"id": "LASERGUN", "name": "14. DEV LAZER SAVAŞI", "desc": "Herkes sınırsız delici lazer silahıyla başlar!"},
	{"id": "SUMO", "name": "15. GERİ TEPME (SUMO)", "desc": "Mermiler 3 kat uzağa fırlatır! Rakipleri arena dışına itip düşür."},
	{"id": "SNOWBALL", "name": "16. KAR TOPU", "desc": "Yürüdükçe önünde kar topu büyür! Boyutuna göre rakipleri uzağa fırlat!"},
	{"id": "MONSTER", "name": "17. O C", "desc": "Ortadaki O C'yi vurursan uyanıp spiral döner ve can azaltır!"},
	{"id": "ESCAPE", "name": "18. CANAVARDAN KAÇ", "desc": "İçinizden biri dev canavar olur! 60 saniye boyunca yakalanmadan kaç!"},
	{"id": "POTATO", "name": "19. SICAK PATATES", "desc": "Elinde kızgın patates yanan 12 sn içinde dokunup başkasına devretmeli!"},
	{"id": "GLUTTON", "name": "20. OBEZ DOYURMACA", "desc": "Hamburger ve pizzaları yiyip devleş! Acı biberlerden kaç, en kilolu kazanır!"}
]

var shop_tab = "SKIN"

var tex_skins = []
var tex_zombie: Texture2D
var tex_robot_enemy: Texture2D
var tex_floor: Texture2D
var tex_wall: Texture2D
var tex_crate: Texture2D
var tex_barrel: Texture2D

var joysticks = []
var player_vels = {}
var local_cds = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
var shoot_cd = 0.0
var dash_cd = 0.0
var muzzle_flashes = {}

var sfx_player: AudioStreamPlayer
var sfx_playback: AudioStreamGeneratorPlayback
var custom_win_player: AudioStreamPlayer
var sound_queue = []

var ui: CanvasLayer
var menu_box: Control
var shop_box: Control
var lobby_box: Control
var hud_box: Control
var net_controls_box: Control
var couch_controls_box: Control

var name_input: LineEdit
var ip_input: LineEdit
var lan_btn: Button
var couch_count_btn: Button
var net_dual_btn: Button
var status_lbl: Label
var menu_coins_lbl: Label
var menu_skin_lbl: Label
var menu_color_lbl: Label

var shop_coins_lbl: Label
var shop_items_box: Control
var shop_skin_tab_btn: Button
var shop_color_tab_btn: Button
var shop_slot_btns = {}
var shop_selected_info_lbl: Label

var host_ip_lbl: Label
var party_list_lbl: Label
var mode_desc_lbl: Label
var lobby_coins_lbl: Label
var lobby_char_lbl: Label
var lobby_slot_btn: Button
var lobby_cap_btn: Button
var lobby_bot_diff_btn: Button
var top_hud_lbl: Label
var sub_hud_lbl: Label
var winner_lbl: Label
var start_btn: Button
var mode_btns = {}

var _web_prev_fire: Dictionary = {}
var _web_sync_cd: float = 0.0
var _web_last_sent_dir: Vector2 = Vector2.ZERO

func _ready():
	my_name = "Oyuncu_" + str(randi_range(10, 99))
	load_progress()
	load_kenney_textures()
	setup_audio()
	setup_ui()
	refresh_menu_preview_labels()
	var err = udp_listener.bind(BROADCAST_PORT, "*")
	if err == OK:
		listener_bound = true

func get_bot_difficulty_name() -> String:
	match bot_difficulty:
		BotDifficulty.EASY:
			return "KOLAY"
		BotDifficulty.HARD:
			return "ZOR"
		_:
			return "NORMAL"

func get_bot_speed_multiplier() -> float:
	var base: float = 1.0
	match bot_difficulty:
		BotDifficulty.EASY:
			base = 0.70
		BotDifficulty.HARD:
			base = 1.12
		_:
			base = 0.90
	if state == "GLUTTON":
		match bot_difficulty:
			BotDifficulty.EASY:
				return base * 0.62
			BotDifficulty.HARD:
				return base * 0.88
			_:
				return base * 0.75
	return base

func get_glutton_growth_multiplier(is_bot: bool) -> float:
	if not is_bot:
		return 1.0
	match bot_difficulty:
		BotDifficulty.EASY:
			return 0.55
		BotDifficulty.HARD:
			return 0.85
		_:
			return 0.70

func _on_cycle_bot_difficulty():
	if not is_host:
		return
	play_sfx("BEEP")
	bot_difficulty = (bot_difficulty + 1) % 3
	update_lobby_ui()

func build_map_layout(m: String, map_variant: int):
	walls.clear()
	boost_pads.clear()

	if m in ["SNOWBALL", "GLUTTON", "SUMO"]:
		if map_variant == 0:
			walls = [
				Rect2(340, 220, 48, 96),
				Rect2(892, 404, 48, 96)
			]
		else:
			walls = [
				Rect2(592, 160, 96, 48),
				Rect2(592, 512, 96, 48)
			]
		return

	if m == "KING":
		if map_variant == 0:
			walls = [
				Rect2(240, 150, 48, 120),
				Rect2(992, 150, 48, 120),
				Rect2(240, 450, 48, 120),
				Rect2(992, 450, 48, 120)
			]
			boost_pads = [
				{"pos": Vector2(150, 360), "dir": Vector2(1, 0)},
				{"pos": Vector2(1130, 360), "dir": Vector2(-1, 0)}
			]
		else:
			walls = [
				Rect2(220, 140, 144, 48),
				Rect2(916, 140, 144, 48),
				Rect2(220, 532, 144, 48),
				Rect2(916, 532, 144, 48)
			]
			boost_pads = [
				{"pos": Vector2(640, 90), "dir": Vector2(0, 1)},
				{"pos": Vector2(640, 630), "dir": Vector2(0, -1)}
			]
		return

	if m in ["MONSTER", "ESCAPE", "POTATO"]:
		if map_variant == 0:
			walls = [
				Rect2(260, 170, 48, 120),
				Rect2(972, 170, 48, 120),
				Rect2(260, 430, 48, 120),
				Rect2(972, 430, 48, 120)
			]
			boost_pads = [
				{"pos": Vector2(640, 110), "dir": Vector2(0, 1)},
				{"pos": Vector2(640, 610), "dir": Vector2(0, -1)}
			]
		else:
			walls = [
				Rect2(440, 130, 120, 48),
				Rect2(720, 130, 120, 48),
				Rect2(440, 542, 120, 48),
				Rect2(720, 542, 120, 48)
			]
			boost_pads = [
				{"pos": Vector2(150, 360), "dir": Vector2(1, 0)},
				{"pos": Vector2(1130, 360), "dir": Vector2(-1, 0)}
			]
		return

	if m == "SOCCER":
		if map_variant == 0:
			boost_pads = [
				{"pos": Vector2(420, 200), "dir": Vector2(1, 0)},
				{"pos": Vector2(860, 520), "dir": Vector2(-1, 0)}
			]
		else:
			walls = [
				Rect2(260, 170, 48, 84),
				Rect2(260, 466, 48, 84),
				Rect2(972, 170, 48, 84),
				Rect2(972, 466, 48, 84)
			]
			boost_pads = [
				{"pos": Vector2(640, 130), "dir": Vector2(0, 1)},
				{"pos": Vector2(640, 590), "dir": Vector2(0, -1)}
			]
		return

	if map_variant == 0:
		walls = [
			Rect2(300, 175, 48, 144),
			Rect2(300, 410, 48, 144),
			Rect2(935, 175, 48, 144),
			Rect2(935, 410, 48, 144),
			Rect2(540, 125, 192, 48),
			Rect2(540, 555, 192, 48)
		]
		boost_pads = [
			{"pos": Vector2(170, 360), "dir": Vector2(1, 0)},
			{"pos": Vector2(1110, 360), "dir": Vector2(-1, 0)}
		]
	else:
		walls = [
			Rect2(544, 240, 48, 96),
			Rect2(688, 240, 48, 96),
			Rect2(544, 384, 48, 96),
			Rect2(688, 384, 48, 96),
			Rect2(220, 140, 144, 48),
			Rect2(916, 140, 144, 48),
			Rect2(220, 532, 144, 48),
			Rect2(916, 532, 144, 48)
		]
		boost_pads = [
			{"pos": Vector2(640, 80), "dir": Vector2(0, 1)},
			{"pos": Vector2(640, 640), "dir": Vector2(0, -1)},
			{"pos": Vector2(150, 360), "dir": Vector2(1, 0)},
			{"pos": Vector2(1130, 360), "dir": Vector2(-1, 0)}
		]

func setup_joysticks(mode_kind: String, count: int = 1):
	joysticks.clear()
	if mode_kind == "SINGLE":
		joysticks.append({
			"slot": 1, "center": Vector2(165, 555), "knob": Vector2(165, 555),
			"radius": 78.0, "max_dist": 58.0, "touch_idx": -2, "vec": Vector2.ZERO,
			"color": Color.CYAN, "press_ms": 0, "moved": false
		})
	else:
		joysticks.append({
			"slot": 1, "center": Vector2(125, 575), "knob": Vector2(125, 575),
			"radius": 62.0, "max_dist": 46.0, "touch_idx": -2, "vec": Vector2.ZERO,
			"color": Color.CYAN, "press_ms": 0, "moved": false
		})
		joysticks.append({
			"slot": 2, "center": Vector2(1155, 575), "knob": Vector2(1155, 575),
			"radius": 62.0, "max_dist": 46.0, "touch_idx": -2, "vec": Vector2.ZERO,
			"color": Color.ORANGE_RED, "press_ms": 0, "moved": false
		})
		if count >= 3:
			joysticks.append({
				"slot": 3, "center": Vector2(125, 130), "knob": Vector2(125, 130),
				"radius": 62.0, "max_dist": 46.0, "touch_idx": -2, "vec": Vector2.ZERO,
				"color": Color.LIME_GREEN, "press_ms": 0, "moved": false
			})
		if count >= 4:
			joysticks.append({
				"slot": 4, "center": Vector2(1155, 130), "knob": Vector2(1155, 130),
				"radius": 62.0, "max_dist": 46.0, "touch_idx": -2, "vec": Vector2.ZERO,
				"color": Color.GOLD, "press_ms": 0, "moved": false
			})

func _input(event):
	if state == "MENU" or state == "LOBBY" or state == "SHOP":
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			for js in joysticks:
				if js["touch_idx"] == -2 and event.position.distance_to(js["center"]) <= js["radius"] * 1.45:
					js["touch_idx"] = event.index
					js["press_ms"] = Time.get_ticks_msec()
					js["moved"] = false
					update_joystick_knob(js, event.position)
					break
		else:
			for js in joysticks:
				if js["touch_idx"] == event.index:
					var tap_dur = Time.get_ticks_msec() - js["press_ms"]
					if not js["moved"] and tap_dur < 280:
						try_action(js["slot"])
					reset_joystick(js)

	elif event is InputEventScreenDrag:
		for js in joysticks:
			if js["touch_idx"] == event.index:
				update_joystick_knob(js, event.position)

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for js in joysticks:
				if js["touch_idx"] == -2 and event.position.distance_to(js["center"]) <= js["radius"] * 1.45:
					js["touch_idx"] = -1
					js["press_ms"] = Time.get_ticks_msec()
					js["moved"] = false
					update_joystick_knob(js, event.position)
					break
		else:
			for js in joysticks:
				if js["touch_idx"] == -1:
					var tap_dur = Time.get_ticks_msec() - js["press_ms"]
					if not js["moved"] and tap_dur < 280:
						try_action(js["slot"])
					reset_joystick(js)

	elif event is InputEventMouseMotion:
		for js in joysticks:
			if js["touch_idx"] == -1:
				update_joystick_knob(js, event.position)

func update_joystick_knob(js: Dictionary, pointer_pos: Vector2):
	var diff = pointer_pos - js["center"]
	var dist = diff.length()
	if dist > 14.0:
		js["moved"] = true
	if dist > js["max_dist"]:
		diff = diff.normalized() * js["max_dist"]
	js["knob"] = js["center"] + diff
	if dist < 10.0:
		js["vec"] = Vector2.ZERO
	else:
		js["vec"] = diff / js["max_dist"]

func reset_joystick(js: Dictionary):
	js["touch_idx"] = -2
	js["knob"] = js["center"]
	js["vec"] = Vector2.ZERO
	js["moved"] = false

func get_joystick_vec(slot: int) -> Vector2:
	for js in joysticks:
		if js["slot"] == slot:
			return js["vec"]
	return Vector2.ZERO

func save_progress():
	local_skins[0] = my_skin_idx
	local_colors[0] = my_color_idx
	var cfg = ConfigFile.new()
	cfg.set_value("player", "name", my_name)
	cfg.set_value("player", "coins", my_coins)
	cfg.set_value("player", "skin_idx", my_skin_idx)
	cfg.set_value("player", "color_idx", my_color_idx)
	cfg.set_value("player", "local_skins", local_skins)
	cfg.set_value("player", "local_colors", local_colors)
	cfg.set_value("player", "unlocked_skins", unlocked_skins)
	cfg.set_value("player", "unlocked_colors", unlocked_colors)
	cfg.set_value("player", "upgrades", my_upgrades)
	cfg.save(SAVE_PATH)

func load_progress():
	var cfg = ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		my_name = cfg.get_value("player", "name", my_name)
		my_coins = cfg.get_value("player", "coins", 150)
		my_skin_idx = cfg.get_value("player", "skin_idx", 0)
		my_color_idx = cfg.get_value("player", "color_idx", 0)
		local_skins = cfg.get_value("player", "local_skins", [my_skin_idx, 0, 0, 0])
		local_colors = cfg.get_value("player", "local_colors", [my_color_idx, 1, 0, 1])
		unlocked_skins = cfg.get_value("player", "unlocked_skins", [0])
		unlocked_colors = cfg.get_value("player", "unlocked_colors", [0, 1])
		my_upgrades = cfg.get_value("player", "upgrades", {"max_hp": 0, "speed": 0})
	while local_skins.size() < 4:
		local_skins.append(0)
	while local_colors.size() < 4:
		local_colors.append(0)
	if not unlocked_skins.has(my_skin_idx): my_skin_idx = 0
	if not unlocked_colors.has(my_color_idx): my_color_idx = 0
	local_skins[0] = my_skin_idx
	local_colors[0] = my_color_idx
	for i in range(4):
		if not unlocked_skins.has(local_skins[i]): local_skins[i] = 0
		if not unlocked_colors.has(local_colors[i]): local_colors[i] = 0

func find_first_png(folder_path: String, keyword: String = "") -> Texture2D:
	var dir = DirAccess.open(folder_path)
	if dir == null: return null
	dir.list_dir_begin()
	var fname = dir.get_next()
	var fallback_tex: Texture2D = null
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".png") and not fname.ends_with(".import"):
			var full = folder_path + "/" + fname
			if fallback_tex == null:
				fallback_tex = load(full)
			if keyword != "" and fname.to_lower().contains(keyword):
				return load(full)
		fname = dir.get_next()
	return fallback_tex

func load_kenney_textures():
	tex_skins = [
		find_first_png("res://PNG/Soldier 1", "gun"),
		find_first_png("res://PNG/Hitman 1", "gun"),
		find_first_png("res://PNG/Survivor 1", "gun"),
		find_first_png("res://PNG/Robot 1", "gun"),
		find_first_png("res://PNG/Man Blue", "gun")
	]
	tex_zombie = find_first_png("res://PNG/Zombie 1", "hold")
	tex_robot_enemy = find_first_png("res://PNG/Robot 1", "hold")
	tex_floor = find_first_png("res://PNG/Tiles", "01")
	tex_wall = find_first_png("res://PNG/Tiles", "15")
	if tex_wall == null: tex_wall = find_first_png("res://PNG/Tiles", "10")
	tex_crate = find_first_png("res://PNG/Tiles", "crate")
	tex_barrel = find_first_png("res://PNG/Tiles", "barrel")

func setup_audio():
	sfx_player = AudioStreamPlayer.new()
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = 0.1
	sfx_player.stream = gen
	sfx_player.volume_db = -6.0
	add_child(sfx_player)
	sfx_player.play()
	sfx_playback = sfx_player.get_stream_playback()

	custom_win_player = AudioStreamPlayer.new()
	custom_win_player.volume_db = -4.0
	add_child(custom_win_player)
	for ext in ["ogg", "mp3", "wav"]:
		var p = "res://tavuklari_pisirmisem." + ext
		if ResourceLoader.exists(p):
			custom_win_player.stream = load(p)
			break

func play_chicken_finale():
	if custom_win_player != null and custom_win_player.stream != null:
		custom_win_player.play()
		return
	var notes = [
		440.0, 440.0, 493.88, 523.25, 493.88, 440.0, 392.0, 440.0,
		523.25, 523.25, 587.33, 659.25, 587.33, 523.25, 493.88, 440.0,
		493.88, 523.25, 493.88, 440.0, 392.0, 349.23, 392.0, 440.0
	]
	var durs = [
		0.14, 0.14, 0.14, 0.22, 0.14, 0.14, 0.16, 0.26,
		0.14, 0.14, 0.14, 0.22, 0.14, 0.14, 0.16, 0.26,
		0.14, 0.14, 0.14, 0.16, 0.14, 0.14, 0.16, 0.36
	]
	var delay_acc = 0.0
	for i in range(notes.size()):
		sound_queue.append({
			"f1": notes[i], "f2": notes[i],
			"t": -delay_acc, "dur": durs[i],
			"noise": 0.04, "vol": 0.24
		})
		delay_acc += durs[i] * 0.95

func play_sfx(type: String):
	if type == "SHOOT":
		sound_queue.append({"f1": 680.0, "f2": 180.0, "t": 0.0, "dur": 0.09, "noise": 0.15, "vol": 0.16})
	elif type == "LASER":
		sound_queue.append({"f1": 1200.0, "f2": 220.0, "t": 0.0, "dur": 0.16, "noise": 0.05, "vol": 0.18})
	elif type == "BOOM":
		sound_queue.append({"f1": 140.0, "f2": 35.0, "t": 0.0, "dur": 0.38, "noise": 0.85, "vol": 0.28})
	elif type == "COIN":
		sound_queue.append({"f1": 880.0, "f2": 1320.0, "t": 0.0, "dur": 0.12, "noise": 0.0, "vol": 0.18})
	elif type == "HIT":
		sound_queue.append({"f1": 240.0, "f2": 90.0, "t": 0.0, "dur": 0.08, "noise": 0.4, "vol": 0.18})
	elif type == "BEEP":
		sound_queue.append({"f1": 950.0, "f2": 950.0, "t": 0.0, "dur": 0.07, "noise": 0.0, "vol": 0.15})
	elif type == "CHICKEN_WIN":
		play_chicken_finale()

func process_audio():
	if sfx_playback == null: return
	var frames = sfx_playback.get_frames_available()
	var rate = 22050.0
	for i in range(frames):
		var sample = 0.0
		for j in range(sound_queue.size() - 1, -1, -1):
			var s = sound_queue[j]
			if s["t"] < 0.0:
				s["t"] += 1.0 / rate
				continue
			var prog = s["t"] / s["dur"]
			var freq = lerp(s["f1"], s["f2"], prog)
			var wave = sin(s["t"] * freq * TAU) * (1.0 - s["noise"]) + randf_range(-1.0, 1.0) * s["noise"]
			var env = 1.0 - prog
			sample += wave * env * s["vol"]
			s["t"] += 1.0 / rate
			if s["t"] >= s["dur"]:
				sound_queue.remove_at(j)
		sample = clamp(sample * MASTER_SFX_VOL, -0.35, 0.35)
		sfx_playback.push_frame(Vector2(sample, sample))

func get_my_lan_ips() -> String:
	var list = []
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			if not list.has(ip): list.append(ip)
	return "127.0.0.1" if list.is_empty() else " veya ".join(list)

func style_card(panel: Panel, bg_col: Color, border_col: Color):
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", sb)

func style_button(btn: Button, accent: Color):
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.17, 0.26, 0.95)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", sb)

	var sb_h = sb.duplicate()
	sb_h.bg_color = Color(0.17, 0.26, 0.38, 1.0)
	btn.add_theme_stylebox_override("hover", sb_h)

	var sb_p = sb.duplicate()
	sb_p.bg_color = accent * 0.45
	btn.add_theme_stylebox_override("pressed", sb_p)

func make_card(parent, pos: Vector2, sz: Vector2, bg_col: Color, border_col: Color) -> Panel:
	var p = Panel.new()
	p.position = pos
	p.size = sz
	style_card(p, bg_col, border_col)
	parent.add_child(p)
	return p

func setup_ui():
	ui = CanvasLayer.new()
	add_child(ui)

	menu_box = Control.new()
	menu_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu_box)

	make_card(menu_box, Vector2(35, 18), Vector2(1210, 74), Color(0.06, 0.1, 0.16, 0.9), Color(0.0, 0.85, 0.85, 0.6))
	add_lbl(menu_box, "GEMARENA 2.0", Vector2(60, 28), 36, Color.CYAN)
	add_lbl(menu_box, "20 Oyun Modu • 40 Harita • Bot Zorluğu & Minimap (v2.0.2)", Vector2(375, 42), 16, Color.LIGHT_SKY_BLUE)
	menu_coins_lbl = add_lbl(menu_box, "ALTIN: 150 G", Vector2(1040, 36), 24, Color.GOLD)

	make_card(menu_box, Vector2(35, 108), Vector2(350, 560), Color(0.06, 0.1, 0.16, 0.9), Color(1.0, 0.8, 0.2, 0.6))
	add_lbl(menu_box, "KARAKTER VİTRİNİ", Vector2(95, 124), 22, Color.GOLD)

	name_input = LineEdit.new()
	name_input.text = my_name
	name_input.position = Vector2(60, 162)
	name_input.size = Vector2(300, 44)
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.add_theme_font_size_override("font_size", 20)
	name_input.text_changed.connect(func(new_t):
		my_name = new_t.strip_edges() if new_t.strip_edges() != "" else my_name
		save_progress()
	)
	menu_box.add_child(name_input)

	var prev_skin_btn = make_btn(menu_box, "<", Vector2(58, 385), Vector2(52, 46), 20, Color.CYAN)
	prev_skin_btn.pressed.connect(func(): cycle_unlocked_skin(-1, 1))
	menu_skin_lbl = add_lbl(menu_box, "ASKER", Vector2(118, 394), 19, Color.WHITE)
	menu_skin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_skin_lbl.size = Vector2(184, 34)
	var next_skin_btn = make_btn(menu_box, ">", Vector2(310, 385), Vector2(52, 46), 20, Color.CYAN)
	next_skin_btn.pressed.connect(func(): cycle_unlocked_skin(1, 1))

	var prev_col_btn = make_btn(menu_box, "<", Vector2(58, 445), Vector2(52, 46), 20, Color.GOLD)
	prev_col_btn.pressed.connect(func(): cycle_unlocked_color(-1, 1))
	menu_color_lbl = add_lbl(menu_box, "ORİJİNAL", Vector2(118, 454), 19, Color.CYAN)
	menu_color_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_color_lbl.size = Vector2(184, 34)
	var next_col_btn = make_btn(menu_box, ">", Vector2(310, 445), Vector2(52, 46), 20, Color.GOLD)
	next_col_btn.pressed.connect(func(): cycle_unlocked_color(1, 1))

	var open_shop_btn = make_btn(menu_box, "★ SKİN & RENK MAĞAZASI\n(O1 - O4 Kişiselleştirme)", Vector2(58, 512), Vector2(304, 72), 18, Color.GOLD)
	open_shop_btn.pressed.connect(_on_open_shop)

	add_lbl(menu_box, "Tek cihazdaki 4 oyuncuya da skin al!", Vector2(74, 598), 15, Color.LIGHT_GRAY)

	make_card(menu_box, Vector2(405, 108), Vector2(410, 480), Color(0.06, 0.1, 0.16, 0.88), Color(0.2, 0.9, 0.5, 0.55))
	add_lbl(menu_box, "HIZLI BAŞLA (İNTERNETSİZ)", Vector2(430, 126), 22, Color.LIME_GREEN)
	add_lbl(menu_box, "Tek tuşla hemen oyuna gir veya 2-4 kişi oyna.", Vector2(430, 160), 15, Color.LIGHT_GRAY)

	var solo_btn = make_btn(menu_box, "⚡ HIZLI BAŞLA\n(Tek Oyuncu • Botlarla Kapış)", Vector2(430, 198), Vector2(360, 112), 19, Color.LIME_GREEN)
	solo_btn.pressed.connect(_on_solo_pressed)

	var couch_btn = make_btn(menu_box, "AYNI CİHAZDA OYNA\n(Tek Ekranda Çok Kişilik)", Vector2(430, 332), Vector2(360, 112), 19, Color.ORANGE)
	couch_btn.pressed.connect(_on_couch_pressed)

	couch_count_btn = make_btn(menu_box, "OYUNCU SAYISI: 2 KİŞİ", Vector2(430, 466), Vector2(360, 75), 19, Color.WHITE)
	couch_count_btn.pressed.connect(_on_cycle_couch_count)

	make_card(menu_box, Vector2(835, 108), Vector2(410, 480), Color(0.06, 0.1, 0.16, 0.88), Color(0.2, 0.85, 1.0, 0.55))
	add_lbl(menu_box, "İNTERNETTEN ONLINE OYNA (6 HANELİ KOD)", Vector2(855, 122), 16, Color.GOLD)

	var web_host_btn = make_btn(menu_box, "🌐 ONLINE ODA KUR (6 HANELİ KOD)", Vector2(858, 152), Vector2(364, 54), 16, Color.GOLD)
	web_host_btn.pressed.connect(func():
		my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
		status_lbl.text = "Online oda oluşturuluyor..."
		WebOnlineBridge.create_online_room()
	)

	var web_code_input = LineEdit.new()
	web_code_input.placeholder_text = "6 HANELİ ODA KODU"
	web_code_input.max_length = 6
	web_code_input.position = Vector2(858, 214)
	web_code_input.size = Vector2(235, 46)
	web_code_input.add_theme_font_size_override("font_size", 18)
	menu_box.add_child(web_code_input)

	var web_join_btn = make_btn(menu_box, "KATIL", Vector2(1103, 214), Vector2(119, 46), 17, Color.LIME_GREEN)
	web_join_btn.pressed.connect(func():
		my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
		var c = web_code_input.text.strip_edges().to_upper()
		if c.length() < 6:
			status_lbl.text = "Lütfen 6 haneli oda kodunu girin!"
			return
		status_lbl.text = "Odaya bağlanılıyor: " + c + "..."
		WebOnlineBridge.join_online_room(my_name, c, local_skins[0], local_colors[0])
	)

	add_lbl(menu_box, "YEREL AĞ (AYNI WI-FI / LAN)", Vector2(858, 274), 14, Color.AQUAMARINE)

	var host_btn = make_btn(menu_box, "LAN PARTİ KUR", Vector2(858, 298), Vector2(178, 46), 15, Color.CYAN)
	host_btn.pressed.connect(_on_host_pressed)

	net_dual_btn = make_btn(menu_box, "2. OYUNCU: KAPALI", Vector2(1044, 298), Vector2(178, 46), 13, Color.LIGHT_GRAY)
	net_dual_btn.pressed.connect(_on_toggle_net_dual)

	lan_btn = make_btn(menu_box, "YEREL AĞDA PARTİ ARANIYOR...", Vector2(858, 354), Vector2(364, 52), 15, Color.SPRING_GREEN)
	lan_btn.disabled = true
	lan_btn.pressed.connect(func(): connect_to_ip(found_host_ip))

	ip_input = LineEdit.new()
	ip_input.placeholder_text = "Kurucu IP (Örn: 192.168.1.35)"
	ip_input.position = Vector2(858, 416)
	ip_input.size = Vector2(235, 44)
	ip_input.add_theme_font_size_override("font_size", 16)
	menu_box.add_child(ip_input)

	var online_btn = make_btn(menu_box, "IP KATIL", Vector2(1103, 416), Vector2(119, 44), 15, Color.CYAN)
	online_btn.pressed.connect(func(): connect_to_ip(ip_input.text.strip_edges()))

	var local_test_btn = make_btn(menu_box, "AYNI PC 2. PENCERE TEST (127.0.0.1)", Vector2(858, 470), Vector2(364, 46), 14, Color.GRAY)
	local_test_btn.pressed.connect(func(): connect_to_ip("127.0.0.1"))

	status_lbl = add_lbl(menu_box, "Hızlı Başla ile hemen oynayabilir veya lobide mod & bot zorluğu seçebilirsin.", Vector2(410, 615), 17, Color.AQUAMARINE)

	# --- 2. MAĞAZA ---
	shop_box = Control.new()
	shop_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_box.visible = false
	ui.add_child(shop_box)

	make_card(shop_box, Vector2(35, 18), Vector2(1210, 74), Color(0.06, 0.1, 0.16, 0.92), Color(1.0, 0.8, 0.2, 0.7))
	var shop_back_btn = make_btn(shop_box, "← ANA MENÜYE DÖN", Vector2(52, 31), Vector2(205, 48), 17, Color.ORANGE_RED)
	shop_back_btn.pressed.connect(func():
		play_sfx("BEEP")
		shop_box.visible = false
		menu_box.visible = true
		state = "MENU"
		refresh_menu_preview_labels()
	)
	add_lbl(shop_box, "KARAKTER & RENK MAĞAZASI", Vector2(285, 32), 32, Color.GOLD)
	shop_coins_lbl = add_lbl(shop_box, "ALTIN: 150 G", Vector2(1020, 35), 24, Color.GOLD)

	make_card(shop_box, Vector2(35, 110), Vector2(330, 550), Color(0.06, 0.1, 0.16, 0.9), Color(0.0, 0.85, 0.85, 0.6))
	add_lbl(shop_box, "OYUNCU SEÇ (TEK CİHAZ)", Vector2(68, 126), 19, Color.CYAN)

	var slot_labels = ["O1 (SEN)", "O2", "O3", "O4"]
	for s_i in range(4):
		var slot_num = s_i + 1
		var bx = 52 + (s_i % 2) * 150
		var by = 160 + (s_i / 2) * 48
		var sb = make_btn(shop_box, slot_labels[s_i], Vector2(bx, by), Vector2(142, 40), 15, Color.CYAN)
		sb.pressed.connect(func():
			play_sfx("BEEP")
			shop_edit_slot = slot_num
			build_shop_grid()
		)
		shop_slot_btns[slot_num] = sb

	shop_selected_info_lbl = add_lbl(shop_box, "ASKER • ORİJİNAL", Vector2(48, 435), 17, Color.GOLD)
	shop_selected_info_lbl.size = Vector2(304, 32)
	shop_selected_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	add_lbl(shop_box, "Açtığın skin ve renkleri\nO1, O2, O3 ve O4 için\nayrı ayrı kuşandırabilirsin!", Vector2(62, 485), 16, Color.LIGHT_GRAY)

	make_card(shop_box, Vector2(385, 110), Vector2(860, 550), Color(0.06, 0.1, 0.16, 0.9), Color(1.0, 0.8, 0.2, 0.5))
	shop_skin_tab_btn = make_btn(shop_box, "KARAKTER SKİNLERİ (5)", Vector2(410, 130), Vector2(395, 54), 19, Color.GOLD)
	shop_skin_tab_btn.pressed.connect(func():
		shop_tab = "SKIN"
		build_shop_grid()
	)
	shop_color_tab_btn = make_btn(shop_box, "ÖZEL RENKLER (8)", Vector2(825, 130), Vector2(395, 54), 19, Color.CYAN)
	shop_color_tab_btn.pressed.connect(func():
		shop_tab = "COLOR"
		build_shop_grid()
	)

	shop_items_box = Control.new()
	shop_items_box.position = Vector2(410, 205)
	shop_items_box.size = Vector2(815, 430)
	shop_box.add_child(shop_items_box)

	# --- 3. PARTİ LOBİSİ ---
	lobby_box = Control.new()
	lobby_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby_box.visible = false
	ui.add_child(lobby_box)

	make_card(lobby_box, Vector2(35, 18), Vector2(1210, 66), Color(0.06, 0.1, 0.16, 0.9), Color(0.0, 0.85, 0.85, 0.6))
	var back_btn = make_btn(lobby_box, "← ANA MENÜ", Vector2(50, 29), Vector2(155, 44), 16, Color.ORANGE_RED)
	back_btn.pressed.connect(_on_back_to_menu)

	add_lbl(lobby_box, "PARTİ LOBİSİ", Vector2(225, 32), 28, Color.CYAN)
	host_ip_lbl = add_lbl(lobby_box, "", Vector2(450, 36), 19, Color.GOLD)
	lobby_coins_lbl = add_lbl(lobby_box, "Altın: 150 G", Vector2(1030, 34), 22, Color.GOLD)

	make_card(lobby_box, Vector2(35, 102), Vector2(300, 565), Color(0.06, 0.1, 0.16, 0.88), Color(0.3, 0.6, 0.8, 0.5))
	add_lbl(lobby_box, "ODADAKİ OYUNCULAR", Vector2(52, 114), 18, Color.LIGHT_SKY_BLUE)

	lobby_cap_btn = make_btn(lobby_box, "KAPASİTE: 24 KİŞİ", Vector2(52, 144), Vector2(266, 36), 14, Color.AQUAMARINE)
	lobby_cap_btn.pressed.connect(_on_cycle_lobby_capacity)

	party_list_lbl = add_lbl(lobby_box, "Oyuncular yükleniyor...", Vector2(52, 190), 15, Color.WHITE)
	party_list_lbl.size = Vector2(268, 385)
	party_list_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD

	var ready_btn = make_btn(lobby_box, "✓ HAZIR DURUMU", Vector2(52, 588), Vector2(266, 58), 19, Color.LIME_GREEN)
	ready_btn.pressed.connect(_on_toggle_ready)

	make_card(lobby_box, Vector2(350, 102), Vector2(315, 565), Color(0.06, 0.1, 0.16, 0.88), Color(1.0, 0.8, 0.2, 0.55))
	add_lbl(lobby_box, "KARAKTER, BOT & GÜÇ", Vector2(372, 118), 18, Color.GOLD)
	lobby_char_lbl = add_lbl(lobby_box, "ASKER", Vector2(370, 292), 16, Color.CYAN)

	lobby_bot_diff_btn = make_btn(lobby_box, "BOT ZORLUĞU: NORMAL", Vector2(370, 320), Vector2(275, 34), 13, Color.GOLD)
	lobby_bot_diff_btn.pressed.connect(_on_cycle_bot_difficulty)

	lobby_slot_btn = make_btn(lobby_box, "DÜZENLENEN: O1", Vector2(370, 358), Vector2(275, 34), 13, Color.AQUAMARINE)
	lobby_slot_btn.pressed.connect(_on_cycle_lobby_slot)

	var l_skin_btn = make_btn(lobby_box, "SKİN DEĞİŞTİR", Vector2(370, 396), Vector2(134, 42), 14, Color.GOLD)
	l_skin_btn.pressed.connect(func():
		cycle_unlocked_skin(1, lobby_edit_slot)
		send_customization_for_slot(lobby_edit_slot)
	)

	var l_col_btn = make_btn(lobby_box, "RENK DEĞİŞTİR", Vector2(511, 396), Vector2(134, 42), 14, Color.CYAN)
	l_col_btn.pressed.connect(func():
		cycle_unlocked_color(1, lobby_edit_slot)
		send_customization_for_slot(lobby_edit_slot)
	)

	var up_hp = make_btn(lobby_box, "+25 CAN (50G)", Vector2(370, 444), Vector2(134, 46), 14, Color.LIME_GREEN)
	up_hp.pressed.connect(func(): buy_upgrade("max_hp", 50))

	var up_spd = make_btn(lobby_box, "+HIZ (50G)", Vector2(511, 444), Vector2(134, 46), 14, Color.ORANGE)
	up_spd.pressed.connect(func(): buy_upgrade("speed", 50))

	var rnd_mode_btn = make_btn(lobby_box, "🎲 RASTGELE MOD SEÇ", Vector2(370, 498), Vector2(275, 58), 18, Color.MAGENTA)
	rnd_mode_btn.pressed.connect(_on_random_mode_pressed)

	add_lbl(lobby_box, "20 Mod • Kuşbakışı Harita Aktif", Vector2(378, 585), 15, Color.LIGHT_GRAY)

	make_card(lobby_box, Vector2(680, 102), Vector2(565, 565), Color(0.06, 0.1, 0.16, 0.88), Color(0.0, 0.9, 0.7, 0.55))
	add_lbl(lobby_box, "OYUN MODU SEÇİMİ (20 MOD • 40 HARİTA)", Vector2(698, 114), 17, Color.AQUAMARINE)

	for idx in range(all_modes.size()):
		var mi = all_modes[idx]
		var col_i = idx % 3
		var row_i = idx / 3
		var bx = 694 + col_i * 181
		var by = 146 + row_i * 51
		var mb = make_btn(lobby_box, mi["name"], Vector2(bx, by), Vector2(175, 44), 11, Color.WHITE)
		var mid = mi["id"]
		mb.pressed.connect(func(): set_game_mode(mid))
		mode_btns[mid] = mb

	mode_desc_lbl = add_lbl(lobby_box, "", Vector2(698, 512), 15, Color.LIGHT_GREEN)
	mode_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	mode_desc_lbl.size = Vector2(530, 55)

	start_btn = make_btn(lobby_box, ">> MAÇI BAŞLAT (RASTGELE HARİTA)", Vector2(696, 585), Vector2(532, 62), 21, Color.LIME_GREEN)
	start_btn.pressed.connect(_on_start_match)

	# --- 4. OYUN İÇİ HUD ---
	hud_box = Control.new()
	hud_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_box.visible = false
	hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_box)

	top_hud_lbl = add_lbl(hud_box, "", Vector2(260, 12), 20, Color.WHITE)
	sub_hud_lbl = add_lbl(hud_box, "", Vector2(260, 40), 16, Color.CYAN)
	winner_lbl = add_lbl(hud_box, "", Vector2(240, 290), 36, Color.GOLD)

	var in_game_lobby_btn = make_btn(hud_box, "<< LOBİ", Vector2(1065, 12), Vector2(92, 36), 14, Color.GOLD)
	in_game_lobby_btn.pressed.connect(_on_in_game_lobby_pressed)

	var in_game_menu_btn = make_btn(hud_box, "[X] MENÜ", Vector2(1165, 12), Vector2(92, 36), 14, Color.ORANGE_RED)
	in_game_menu_btn.pressed.connect(_on_back_to_menu)

	net_controls_box = Control.new()
	net_controls_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	net_controls_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_box.add_child(net_controls_box)

	var fire_btn = make_btn(net_controls_box, "ATEŞ / ŞUT", Vector2(1035, 515), Vector2(160, 130), 20, Color.ORANGE_RED)
	fire_btn.button_down.connect(func(): try_action(1))

	var dash_btn = make_btn(net_controls_box, "ATIL", Vector2(900, 545), Vector2(115, 100), 22, Color.CYAN)
	dash_btn.button_down.connect(func(): try_dash(1))

	couch_controls_box = Control.new()
	couch_controls_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	couch_controls_box.visible = false
	couch_controls_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_box.add_child(couch_controls_box)

func build_couch_fire_buttons(count: int):
	for child in couch_controls_box.get_children():
		child.queue_free()

	var f1 = make_btn(couch_controls_box, "AKSİYON\nO1", Vector2(210, 535), Vector2(88, 88), 15, Color.CYAN)
	f1.button_down.connect(func(): try_action(1))

	var f2 = make_btn(couch_controls_box, "AKSİYON\nO2", Vector2(982, 535), Vector2(88, 88), 15, Color.ORANGE_RED)
	f2.button_down.connect(func(): try_action(2))

	if count >= 3:
		var f3 = make_btn(couch_controls_box, "AKSİYON\nO3", Vector2(210, 86), Vector2(88, 88), 15, Color.LIME_GREEN)
		f3.button_down.connect(func(): try_action(3))

	if count >= 4:
		var f4 = make_btn(couch_controls_box, "AKSİYON\nO4", Vector2(982, 86), Vector2(88, 88), 15, Color.GOLD)
		f4.button_down.connect(func(): try_action(4))

func refresh_menu_preview_labels():
	menu_coins_lbl.text = "ALTIN: " + str(my_coins) + " G"
	menu_skin_lbl.text = skins[my_skin_idx]
	menu_color_lbl.text = color_names[my_color_idx]
	menu_color_lbl.add_theme_color_override("font_color", palette[my_color_idx])

func cycle_unlocked_skin(step: int, slot: int = 1):
	play_sfx("BEEP")
	if unlocked_skins.is_empty(): unlocked_skins = [0]
	var cur_s = local_skins[slot - 1]
	var pos_in_list = unlocked_skins.find(cur_s)
	if pos_in_list == -1: pos_in_list = 0
	pos_in_list = (pos_in_list + step + unlocked_skins.size()) % unlocked_skins.size()
	var chosen = unlocked_skins[pos_in_list]
	local_skins[slot - 1] = chosen
	if slot == 1:
		my_skin_idx = chosen
	save_progress()
	refresh_menu_preview_labels()

func cycle_unlocked_color(step: int, slot: int = 1):
	play_sfx("BEEP")
	if unlocked_colors.is_empty(): unlocked_colors = [0]
	var cur_c = local_colors[slot - 1]
	var pos_in_list = unlocked_colors.find(cur_c)
	if pos_in_list == -1: pos_in_list = 0
	pos_in_list = (pos_in_list + step + unlocked_colors.size()) % unlocked_colors.size()
	var chosen = unlocked_colors[pos_in_list]
	local_colors[slot - 1] = chosen
	if slot == 1:
		my_color_idx = chosen
	save_progress()
	refresh_menu_preview_labels()

func _on_open_shop():
	play_sfx("COIN")
	state = "SHOP"
	shop_edit_slot = 1
	menu_box.visible = false
	shop_box.visible = true
	build_shop_grid()

func build_shop_grid():
	shop_coins_lbl.text = "ALTIN: " + str(my_coins) + " G"
	var active_s = local_skins[shop_edit_slot - 1]
	var active_c = local_colors[shop_edit_slot - 1]

	for s_num in shop_slot_btns.keys():
		var sb: Button = shop_slot_btns[s_num]
		if s_num == shop_edit_slot:
			style_button(sb, Color.GOLD)
			sb.add_theme_color_override("font_color", Color.GOLD)
		else:
			style_button(sb, Color(0.25, 0.35, 0.5))
			sb.add_theme_color_override("font_color", Color.WHITE)

	shop_selected_info_lbl.text = "O" + str(shop_edit_slot) + ": " + skins[active_s] + " • " + color_names[active_c]
	shop_selected_info_lbl.add_theme_color_override("font_color", palette[active_c])

	for ch in shop_items_box.get_children():
		ch.queue_free()

	if shop_tab == "SKIN":
		style_button(shop_skin_tab_btn, Color.GOLD)
		style_button(shop_color_tab_btn, Color(0.25, 0.35, 0.5))
		for i in range(skins.size()):
			var col_i = i % 3
			var row_i = i / 3
			var card_pos = Vector2(col_i * 272, row_i * 215)
			var owned = unlocked_skins.has(i)
			var equipped = (active_s == i)
			var border = Color.LIME_GREEN if equipped else (Color.CYAN if owned else Color.GOLD)
			make_card(shop_items_box, card_pos, Vector2(256, 198), Color(0.08, 0.13, 0.21, 0.95), border)

			var title = add_lbl(shop_items_box, skins[i], card_pos + Vector2(16, 14), 20, Color.WHITE)
			title.size = Vector2(224, 30)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

			if i < tex_skins.size() and tex_skins[i] != null:
				var tr = TextureRect.new()
				tr.texture = tex_skins[i]
				tr.position = card_pos + Vector2(96, 52)
				tr.size = Vector2(64, 64)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.modulate = palette[active_c]
				shop_items_box.add_child(tr)

			var btn_txt = ("✓ O" + str(shop_edit_slot) + " SEÇİLİ") if equipped else (("O" + str(shop_edit_slot) + " KUŞAN") if owned else ("SATIN AL (" + str(skin_prices[i]) + "G)"))
			var btn_col = Color.LIME_GREEN if equipped else (Color.CYAN if owned else Color.GOLD)
			var b = make_btn(shop_items_box, btn_txt, card_pos + Vector2(22, 132), Vector2(212, 48), 15, btn_col)
			var idx = i
			b.pressed.connect(func(): on_shop_skin_click(idx))
	else:
		style_button(shop_color_tab_btn, Color.GOLD)
		style_button(shop_skin_tab_btn, Color(0.25, 0.35, 0.5))
		for i in range(palette.size()):
			var col_i = i % 4
			var row_i = i / 4
			var card_pos = Vector2(col_i * 204, row_i * 215)
			var owned = unlocked_colors.has(i)
			var equipped = (active_c == i)
			var border = Color.LIME_GREEN if equipped else (Color.CYAN if owned else Color.GOLD)
			make_card(shop_items_box, card_pos, Vector2(190, 198), Color(0.08, 0.13, 0.21, 0.95), border)

			var title = add_lbl(shop_items_box, color_names[i], card_pos + Vector2(10, 14), 17, palette[i])
			title.size = Vector2(170, 28)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

			var swatch = ColorRect.new()
			swatch.color = palette[i]
			swatch.position = card_pos + Vector2(65, 54)
			swatch.size = Vector2(60, 60)
			shop_items_box.add_child(swatch)

			var btn_txt = ("✓ O" + str(shop_edit_slot) + " SEÇİLİ") if equipped else (("O" + str(shop_edit_slot) + " SEÇ") if owned else (str(color_prices[i]) + " ALTIN"))
			var btn_col = Color.LIME_GREEN if equipped else (Color.CYAN if owned else Color.GOLD)
			var b = make_btn(shop_items_box, btn_txt, card_pos + Vector2(18, 132), Vector2(154, 48), 14, btn_col)
			var idx = i
			b.pressed.connect(func(): on_shop_color_click(idx))

func equip_skin_for_slot(slot: int, idx: int):
	local_skins[slot - 1] = idx
	if slot == 1:
		my_skin_idx = idx

func equip_color_for_slot(slot: int, idx: int):
	local_colors[slot - 1] = idx
	if slot == 1:
		my_color_idx = idx

func on_shop_skin_click(idx: int):
	if unlocked_skins.has(idx):
		play_sfx("BEEP")
		equip_skin_for_slot(shop_edit_slot, idx)
		save_progress()
		build_shop_grid()
	elif my_coins >= skin_prices[idx]:
		my_coins -= skin_prices[idx]
		unlocked_skins.append(idx)
		equip_skin_for_slot(shop_edit_slot, idx)
		play_sfx("COIN")
		save_progress()
		build_shop_grid()
	else:
		play_sfx("HIT")

func on_shop_color_click(idx: int):
	if unlocked_colors.has(idx):
		play_sfx("BEEP")
		equip_color_for_slot(shop_edit_slot, idx)
		save_progress()
		build_shop_grid()
	elif my_coins >= color_prices[idx]:
		my_coins -= color_prices[idx]
		unlocked_colors.append(idx)
		equip_color_for_slot(shop_edit_slot, idx)
		play_sfx("COIN")
		save_progress()
		build_shop_grid()
	else:
		play_sfx("HIT")

func add_lbl(parent, txt, pos, sz, col) -> Label:
	var l = Label.new()
	l.text = txt
	l.position = pos
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func make_btn(parent, txt, pos, sz, fsz, accent: Color = Color.CYAN) -> Button:
	var b = Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.add_theme_font_size_override("font_size", fsz)
	style_button(b, accent)
	parent.add_child(b)
	return b

func _on_in_game_lobby_pressed():
	play_sfx("BEEP")
	if is_host:
		if session_type == "NET":
			rpc("client_back_lobby")
		elif session_type == "WEB_ONLINE":
			WebOnlineBridge.send_host_sync({"kind": "BACK_LOBBY"})
		back_lobby_local()
	else:
		back_lobby_local()

func _on_back_to_menu():
	play_sfx("BEEP")
	if session_type == "WEB_ONLINE":
		WebOnlineBridge.disconnect_ws()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	players.clear()
	joysticks.clear()
	state = "MENU"
	lobby_box.visible = false
	hud_box.visible = false
	menu_box.visible = true
	refresh_menu_preview_labels()

func _on_cycle_couch_count():
	play_sfx("BEEP")
	local_player_count += 1
	if local_player_count > 4: local_player_count = 2
	couch_count_btn.text = "OYUNCU SAYISI: " + str(local_player_count) + " KİŞİ"

func _on_toggle_net_dual():
	play_sfx("BEEP")
	net_dual_player = not net_dual_player
	if net_dual_player:
		net_dual_btn.text = "BU CİHAZDA 2. OYUNCU: AÇIK"
		style_button(net_dual_btn, Color.LIME_GREEN)
	else:
		net_dual_btn.text = "BU CİHAZDA 2. OYUNCU: KAPALI"
		style_button(net_dual_btn, Color.LIGHT_GRAY)

func get_net_player_id(local_slot: int) -> int:
	if local_slot == 1:
		return my_id
	return my_id * 100 + 2

func _on_solo_pressed():
	play_sfx("COIN")
	session_type = "SOLO"
	is_host = true
	my_id = 1
	players.clear()
	my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
	register_player(1, my_name, false, local_skins[0], local_colors[0])
	register_player(101, "Bot_Alfa", true, 1, 2)
	register_player(102, "Bot_Beta", true, 3, 4)
	register_player(103, "Bot_Gama", true, 4, 5)
	host_ip_lbl.text = "Tek Oyunculu (3 Akıllı Bot)"
	open_lobby()

func _on_couch_pressed():
	play_sfx("COIN")
	session_type = "LOCAL_COUCH"
	is_host = true
	my_id = 1
	players.clear()
	register_player(1, my_name + " (O1)", false, local_skins[0], local_colors[0])
	for i in range(2, local_player_count + 1):
		register_player(i, "Oyuncu " + str(i), false, local_skins[i - 1], local_colors[i - 1])
	host_ip_lbl.text = "Aynı Cihaz (" + str(local_player_count) + " Kişi)"
	open_lobby()

func _on_host_pressed():
	if OS.has_feature("web"):
		status_lbl.text = "Tarayıcıda LAN yerine üstteki ONLINE ODA KUR butonunu kullanın!"
		return
	session_type = "NET"
	my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(PORT, 32)
	if err != OK:
		status_lbl.text = "HATA: Sunucu kurulamadı! Bu cihazda zaten açık bir parti var."
		return
	multiplayer.multiplayer_peer = peer
	is_host = true
	my_id = 1
	players.clear()
	register_player(1, my_name, false, local_skins[0], local_colors[0])
	if net_dual_player:
		register_player(get_net_player_id(2), my_name + " (O2)", false, local_skins[1], local_colors[1])
	host_local_ips = get_my_lan_ips()
	host_ip_lbl.text = "IP: " + host_local_ips
	udp_broadcaster.set_broadcast_enabled(true)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_left):
		multiplayer.peer_disconnected.connect(_on_peer_left)
	open_lobby()

func _on_peer_left(id: int):
	if is_host:
		players.erase(id)
		players.erase(id * 100 + 2)

func connect_to_ip(ip: String):
	if ip == "":
		status_lbl.text = "Lütfen geçerli bir IP adresi girin."
		return
	session_type = "NET"
	is_host = false
	my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(ip, PORT)
	if err != OK:
		status_lbl.text = "Bağlantı başlatılamadı! IP adresini kontrol edin."
		return
	multiplayer.multiplayer_peer = peer
	status_lbl.text = "Bağlanılıyor: " + ip + " (Bekleyin...)"
	if not multiplayer.connected_to_server.is_connected(_on_connected_ok):
		multiplayer.connected_to_server.connect(_on_connected_ok)
	if not multiplayer.connection_failed.is_connected(_on_connected_fail):
		multiplayer.connection_failed.connect(_on_connected_fail)

func _on_connected_ok():
	my_id = multiplayer.get_unique_id()
	rpc_id(1, "rpc_register", my_name, net_dual_player, local_skins[0], local_colors[0], local_skins[1], local_colors[1])
	open_lobby()

func _on_connected_fail():
	status_lbl.text = "BAĞLANTI BAŞARISIZ! Kurucu ile aynı ağda olduğunuzdan emin olun."

@rpc("any_peer", "reliable")
func rpc_register(p_name: String, has_second: bool, s1: int, c1: int, s2: int = 1, c2: int = 1):
	if is_host:
		var sid = multiplayer.get_remote_sender_id()
		if max_lobby_players > 0 and players.size() >= max_lobby_players:
			return
		register_player(sid, p_name, false, s1, c1)
		if has_second and (max_lobby_players == 0 or players.size() < max_lobby_players):
			register_player(sid * 100 + 2, p_name + " (O2)", false, s2, c2)

func register_player(id: int, p_name: String, is_bot: bool, s_idx: int = 0, c_idx: int = 0):
	var ang = (players.size() * 0.65)
	var start_pos = Vector2(640, 360) + Vector2.RIGHT.rotated(ang) * 210.0
	players[id] = {
		"name": p_name,
		"is_bot": is_bot,
		"pos": start_pos,
		"color": palette[c_idx % palette.size()],
		"skin": s_idx % skins.size(),
		"ready": true,
		"score": 0.0,
		"hp": 100 + my_upgrades["max_hp"] * 25,
		"max_hp": 100 + my_upgrades["max_hp"] * 25,
		"bonus_spd": my_upgrades["speed"] * 35.0,
		"alive": true,
		"bomb": false, "shield": 0.0, "triple": 0.0, "speed": 0.0, "laser_gun": 0.0,
		"snow_size": 0.0, "stun": 0.0,
		"pass_cd": 0.0, "flag_cd": 0.0, "pad_cd": 0.0,
		"is_hunter": false,
		"fat_scale": 1.0,
		"last_dir": Vector2.RIGHT, "walk_phase": 0.0, "bot_cd": 0.0
	}

func open_lobby():
	state = "LOBBY"
	lobby_edit_slot = 1
	menu_box.visible = false
	shop_box.visible = false
	lobby_box.visible = true
	start_btn.visible = is_host
	lobby_cap_btn.visible = is_host
	lobby_bot_diff_btn.visible = is_host
	update_lobby_ui()

func _on_cycle_lobby_capacity():
	if not is_host: return
	play_sfx("BEEP")
	var steps = [8, 16, 20, 24, 32, 0]
	var idx = steps.find(max_lobby_players)
	max_lobby_players = steps[(idx + 1) % steps.size()]
	update_lobby_ui()

func _on_cycle_lobby_slot():
	play_sfx("BEEP")
	var max_slots = local_player_count if session_type == "LOCAL_COUCH" else (2 if (session_type == "NET" and net_dual_player) else 1)
	lobby_edit_slot += 1
	if lobby_edit_slot > max_slots:
		lobby_edit_slot = 1
	update_lobby_ui()

func buy_upgrade(type: String, cost: int):
	if my_coins < cost: return
	my_coins -= cost
	my_upgrades[type] += 1
	play_sfx("COIN")
	save_progress()
	send_customization_for_slot(1)

func send_customization_for_slot(slot: int):
	var s_val = local_skins[slot - 1]
	var c_val = local_colors[slot - 1]
	if session_type == "LOCAL_COUCH":
		apply_customization(slot, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])
	elif session_type == "WEB_ONLINE":
		if is_host:
			apply_customization(1, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])
		else:
			apply_customization(my_id, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])
			WebOnlineBridge.send_client_input({"kind": "CUSTOM", "skin": s_val, "color": c_val})
	elif session_type == "NET":
		var target_id = get_net_player_id(slot)
		if is_host:
			apply_customization(target_id, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])
		else:
			rpc_id(1, "rpc_customize_slot", slot, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])
	else:
		apply_customization(1, c_val, s_val, my_upgrades["max_hp"], my_upgrades["speed"])

@rpc("any_peer", "reliable")
func rpc_customize_slot(slot: int, c_i: int, s_i: int, hp_up: int, spd_up: int):
	var sid = multiplayer.get_remote_sender_id()
	if is_host:
		var target_id = sid if slot == 1 else (sid * 100 + 2)
		apply_customization(target_id, c_i, s_i, hp_up, spd_up)

func apply_customization(id: int, c_i: int, s_i: int, hp_up: int, spd_up: int):
	if not players.has(id): return
	players[id]["color"] = palette[c_i % palette.size()]
	players[id]["skin"] = s_i % skins.size()
	players[id]["max_hp"] = 100 + hp_up * 25
	players[id]["bonus_spd"] = spd_up * 35.0

func _on_toggle_ready():
	play_sfx("BEEP")
	if is_host: players[my_id]["ready"] = not players[my_id]["ready"]
	elif session_type == "NET": rpc_id(1, "rpc_toggle_ready")

@rpc("any_peer", "reliable")
func rpc_toggle_ready():
	var sid = multiplayer.get_remote_sender_id()
	if is_host and players.has(sid): players[sid]["ready"] = not players[sid]["ready"]

func set_game_mode(m: String):
	play_sfx("BEEP")
	if is_host:
		selected_mode = m
		update_lobby_ui()

func _on_random_mode_pressed():
	if not is_host: return
	var rnd = all_modes[randi() % all_modes.size()]["id"]
	set_game_mode(rnd)

func _on_start_match():
	if not is_host: return
	var chosen_map = randi() % 2
	if session_type == "NET":
		rpc("client_start_match", selected_mode, chosen_map)
	elif session_type == "WEB_ONLINE":
		WebOnlineBridge.send_host_sync({"kind": "START_MATCH", "mode": selected_mode, "map": chosen_map})
	start_match_local(selected_mode, chosen_map)

@rpc("authority", "reliable")
func client_start_match(m: String, map_v: int):
	start_match_local(m, map_v)

func start_match_local(m: String, map_v: int):
	state = m
	active_map_idx = map_v
	build_map_layout(m, map_v)

	lobby_box.visible = false
	hud_box.visible = true
	winner_lbl.text = ""
	particles.clear()
	footprints.clear()
	floating_texts.clear()
	shockwaves.clear()
	player_vels.clear()
	last_beep_sec = 99
	monster_banner_timer = 0.0

	if session_type == "LOCAL_COUCH":
		net_controls_box.visible = false
		couch_controls_box.visible = true
		setup_joysticks("MULTI", local_player_count)
		build_couch_fire_buttons(local_player_count)
	elif session_type == "NET" and net_dual_player:
		net_controls_box.visible = false
		couch_controls_box.visible = true
		setup_joysticks("MULTI", 2)
		build_couch_fire_buttons(2)
	else:
		net_controls_box.visible = true
		couch_controls_box.visible = false
		setup_joysticks("SINGLE", 1)

	if is_host:
		crystals.clear()
		bullets.clear()
		powerups.clear()
		crates.clear()
		barrels.clear()
		tnts.clear()
		nitros.clear()
		enemies.clear()
		lasers.clear()
		mines.clear()
		snowballs.clear()
		foods.clear()
		ball = {"pos": Vector2(640, 360), "vel": Vector2.ZERO, "owner": -1, "cd": 0.0, "stuck_timer": 0.0}
		flag_pos = Vector2(640, 360)
		flag_carrier = -1
		monster = {"pos": Vector2(640, 360), "home": Vector2(640, 360), "state": "SLEEP", "angle": 0.0, "radius": 0.0, "spin": 0.0}
		round_timer = 60.0 if m == "ESCAPE" else 75.0
		bomb_timer = 15.0 if m == "BOMB" else 12.0
		wave_num = 1
		wave_spawn_cd = 1.5
		laser_spawn_timer = 1.8
		mine_spawn_timer = 1.4
		food_spawn_timer = 0.4

		var p_keys = players.keys()
		var p_count = max(1, p_keys.size())
		var idx = 0
		for pid in p_keys:
			var p = players[pid]
			var ang = (float(idx) / float(p_count)) * TAU
			var spawn_pt = Vector2(640, 360) + Vector2(cos(ang) * 440.0, sin(ang) * 220.0)
			if hits_wall(spawn_pt, 22.0):
				spawn_pt = find_free_spot(22.0)
			p["pos"] = spawn_pt
			p["score"] = 0.0
			p["hp"] = 1 if m == "ONESHOT" else p["max_hp"]
			p["alive"] = true
			p["bomb"] = false
			p["is_hunter"] = false
			p["fat_scale"] = 1.0
			p["shield"] = 0.0
			p["triple"] = 999.0 if m == "SHOTGUN" else 0.0
			p["speed"] = 999.0 if m == "TURBO" else 0.0
			p["laser_gun"] = 999.0 if m == "LASERGUN" else 0.0
			p["snow_size"] = 0.0
			p["stun"] = 0.0
			p["pass_cd"] = 0.0
			p["flag_cd"] = 0.0
			p["pad_cd"] = 0.0
			idx += 1

		if m == "MONSTER":
			spawn_monster_map_objects()
			for i in range(3):
				powerups.append({"pos": find_free_spot(26.0), "type": "HEAL"})
		elif m == "GLUTTON":
			for i in range(14):
				spawn_glutton_food()
		elif m not in ["SOCCER", "SNOWBALL", "ESCAPE", "POTATO", "SUMO"]:
			spawn_map_props()

		if m in ["BOMB", "POTATO"] and p_keys.size() > 0:
			var r_id = p_keys[randi() % p_keys.size()]
			players[r_id]["bomb"] = true
			players[r_id]["pass_cd"] = 1.0
		elif m == "ESCAPE" and p_keys.size() > 0:
			var hunter_id = p_keys[randi() % p_keys.size()]
			players[hunter_id]["is_hunter"] = true
			players[hunter_id]["pos"] = Vector2(640, 360)
		elif m in CRYSTAL_MODES:
			for i in range(6): spawn_crystal()
			for i in range(3): spawn_powerup()
		if m == "MINES":
			for i in range(7): spawn_mine()

func spawn_glutton_food():
	var f_types = [
		{"kind": "BURGER", "val": 12.0, "scale": 0.10, "col": Color.ORANGE},
		{"kind": "PIZZA", "val": 18.0, "scale": 0.14, "col": Color.GOLD},
		{"kind": "CAKE", "val": 25.0, "scale": 0.18, "col": Color.HOT_PINK},
		{"kind": "CHILI", "val": -15.0, "scale": -0.12, "col": Color.RED}
	]
	var chosen = f_types[randi() % f_types.size()]
	var pt = find_free_spot(20.0)
	foods.append({
		"pos": pt,
		"kind": chosen["kind"],
		"val": chosen["val"],
		"scale": chosen["scale"],
		"col": chosen["col"]
	})

func spawn_monster_map_objects():
	for i in range(6):
		var pt = find_free_spot(32.0)
		barrels.append({"pos": pt, "hp": 25})
	for i in range(5):
		var pt = find_free_spot(32.0)
		tnts.append({"pos": pt, "timer": -1.0})
	for i in range(5):
		var pt = find_free_spot(32.0)
		nitros.append({"pos": pt})

func find_free_spot(rad: float) -> Vector2:
	for _t in range(25):
		var pt = Vector2(randf_range(110, 1170), randf_range(95, 625))
		if pt.distance_to(Vector2(640, 360)) < 110.0: continue
		if hits_wall(pt, rad): continue
		var too_close = false
		for pid in players.keys():
			if players[pid]["pos"].distance_to(pt) < 75.0:
				too_close = true
				break
		if not too_close:
			return pt
	return Vector2(360, 360)

func spawn_map_props():
	var crate_spots = [Vector2(450, 250), Vector2(830, 250), Vector2(450, 470), Vector2(830, 470), Vector2(640, 190), Vector2(640, 530)]
	for cs in crate_spots:
		if not hits_wall(cs, 24.0):
			crates.append({"pos": cs, "hp": 40})
	var barrel_spots = [Vector2(240, 240), Vector2(1040, 240), Vector2(240, 480), Vector2(1040, 480)]
	for bs in barrel_spots:
		if not hits_wall(bs, 24.0):
			barrels.append({"pos": bs, "hp": 20})

func spawn_crystal():
	if state not in CRYSTAL_MODES:
		return
	if crystals.size() >= 6:
		return
	for _try in range(10):
		var pt = Vector2(randf_range(100, 1180), randf_range(90, 630))
		if not hits_wall(pt, 25.0):
			crystals.append(pt)
			return
	crystals.append(Vector2(640, 190))

func spawn_powerup():
	var types = ["TRIPLE", "SHIELD", "SPEED", "LASER_GUN", "HEAL"]
	for _try in range(10):
		var pt = Vector2(randf_range(120, 1160), randf_range(100, 620))
		if not hits_wall(pt, 25.0):
			powerups.append({"pos": pt, "type": types[randi() % types.size()]})
			return

func spawn_mine():
	if state != "MINES":
		return
	for _try in range(10):
		var pt = Vector2(randf_range(110, 1170), randf_range(95, 625))
		if not hits_wall(pt, 24.0):
			mines.append({"pos": pt, "arm": 1.3})
			return

func send_lan_beacon():
	var pkt = "ARENA_PARTY_V7".to_utf8_buffer()
	udp_broadcaster.set_dest_address("255.255.255.255", BROADCAST_PORT)
	udp_broadcaster.put_packet(pkt)
	udp_broadcaster.set_dest_address("127.0.0.1", BROADCAST_PORT)
	udp_broadcaster.put_packet(pkt)

func _process(delta):
	_update_web_online_actors(delta)
	global_time += delta
	shake_amount = max(0.0, shake_amount - delta * 28.0)
	monster_banner_timer = max(0.0, monster_banner_timer - delta)
	for k in muzzle_flashes.keys():
		muzzle_flashes[k] = max(0.0, muzzle_flashes[k] - delta)
	update_visual_fx(delta)
	process_audio()

	if state == "MENU":
		if listener_bound:
			while udp_listener.get_available_packet_count() > 0:
				if udp_listener.get_packet().get_string_from_utf8() == "ARENA_PARTY_V7":
					found_host_ip = udp_listener.get_packet_ip()
					lan_btn.disabled = false
					lan_btn.text = "✓ LAN PARTİSİNE KATIL (" + found_host_ip + ")"
					status_lbl.text = "Parti bulundu! Katılmak için yeşil butona basın."
		queue_redraw()
		return

	if state == "SHOP":
		queue_redraw()
		return

	if state == "LOBBY":
		lobby_coins_lbl.text = "Altın: " + str(my_coins) + " G"
		var cur_s = local_skins[lobby_edit_slot - 1]
		var cur_c = local_colors[lobby_edit_slot - 1]
		lobby_char_lbl.text = "O" + str(lobby_edit_slot) + ": " + skins[cur_s] + " (" + color_names[cur_c] + ")"
		lobby_slot_btn.text = "DÜZENLENEN: O" + str(lobby_edit_slot) + " (Değiştir)"
		lobby_bot_diff_btn.text = "BOT ZORLUĞU: " + get_bot_difficulty_name()
		if is_host:
			if session_type == "NET":
				broadcast_timer -= delta
				if broadcast_timer <= 0:
					broadcast_timer = 0.4
					send_lan_beacon()
				rpc("sync_lobby", players, selected_mode, host_local_ips, max_lobby_players, bot_difficulty)
			elif session_type == "WEB_ONLINE":
				broadcast_timer -= delta
				if broadcast_timer <= 0:
					broadcast_timer = 0.35
					WebOnlineBridge.send_host_sync({
						"kind": "LOBBY",
						"players": var_to_str(players),
						"mode": selected_mode,
						"code": WebOnlineBridge.current_room_code,
						"cap": max_lobby_players,
						"bot_diff": bot_difficulty
					})
			update_lobby_ui()
		queue_redraw()
		return

	shoot_cd = max(0.0, shoot_cd - delta)
	dash_cd = max(0.0, dash_cd - delta)
	for i in range(1, 5):
		local_cds[i] = max(0.0, local_cds[i] - delta)

	if session_type == "LOCAL_COUCH":
		var v1 = get_joystick_vec(1)
		if Input.is_key_pressed(KEY_W): v1.y -= 1
		if Input.is_key_pressed(KEY_S): v1.y += 1
		if Input.is_key_pressed(KEY_A): v1.x -= 1
		if Input.is_key_pressed(KEY_D): v1.x += 1
		if Input.is_key_pressed(KEY_SPACE): try_action(1)
		move_player(1, v1.limit_length(1.0), delta)

		var v2 = get_joystick_vec(2)
		if Input.is_action_pressed("ui_up"): v2.y -= 1
		if Input.is_action_pressed("ui_down"): v2.y += 1
		if Input.is_action_pressed("ui_left"): v2.x -= 1
		if Input.is_action_pressed("ui_right"): v2.x += 1
		if Input.is_action_just_pressed("ui_accept"): try_action(2)
		move_player(2, v2.limit_length(1.0), delta)

		move_player(3, get_joystick_vec(3).limit_length(1.0), delta)
		move_player(4, get_joystick_vec(4).limit_length(1.0), delta)

	elif session_type == "NET" and net_dual_player:
		var v1 = get_joystick_vec(1)
		if Input.is_key_pressed(KEY_W): v1.y -= 1
		if Input.is_key_pressed(KEY_S): v1.y += 1
		if Input.is_key_pressed(KEY_A): v1.x -= 1
		if Input.is_key_pressed(KEY_D): v1.x += 1
		if Input.is_key_pressed(KEY_SPACE): try_action(1)
		var n1 = v1.limit_length(1.0)
		if is_host: move_player(get_net_player_id(1), n1, delta)
		elif n1.length() > 0.05: rpc_id(1, "rpc_move", get_net_player_id(1), n1, delta)

		var v2 = get_joystick_vec(2)
		if Input.is_action_pressed("ui_up"): v2.y -= 1
		if Input.is_action_pressed("ui_down"): v2.y += 1
		if Input.is_action_pressed("ui_left"): v2.x -= 1
		if Input.is_action_pressed("ui_right"): v2.x += 1
		if Input.is_action_just_pressed("ui_accept"): try_action(2)
		var n2 = v2.limit_length(1.0)
		if is_host: move_player(get_net_player_id(2), n2, delta)
		elif n2.length() > 0.05: rpc_id(1, "rpc_move", get_net_player_id(2), n2, delta)

	else:
		var iv = get_joystick_vec(1)
		if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W): iv.y -= 1
		if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S): iv.y += 1
		if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A): iv.x -= 1
		if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D): iv.x += 1
		if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_SPACE): try_action(1)

		var niv = iv.limit_length(1.0)
		if session_type == "WEB_ONLINE" and not is_host:
			_send_web_client_move_if_needed(niv)
		elif is_host:
			move_player(1, niv, delta)
		elif niv.length() > 0.05:
			rpc_id(1, "rpc_move", my_id, niv, delta)

	if is_host:
		if session_type == "SOLO":
			update_bots_ai(delta)
		update_server_logic(delta)
		if session_type == "NET":
			rpc("sync_game", state, active_map_idx, players, crystals, bullets, powerups, crates, barrels, tnts, nitros, enemies, lasers, mines, snowballs, foods, monster, monster_banner_timer, ball, flag_pos, flag_carrier, king_zone, king_contested, round_timer, bomb_timer, wave_num, winner_lbl.text)
		elif session_type == "WEB_ONLINE":
			_broadcast_web_game_state(delta)
		update_hud()

	queue_redraw()

func update_bots_ai(delta: float):
	var diff_mult: float = get_bot_speed_multiplier()
	for pid in players.keys():
		var bot = players[pid]
		if not bot["is_bot"] or not bot["alive"] or bot["stun"] > 0: continue
		bot["bot_cd"] = max(0.0, bot["bot_cd"] - delta)

		var target_pos = Vector2(640, 360)
		var should_shoot = false
		var dodge_vec = Vector2.ZERO

		if state in ["ONESHOT", "ARENA", "SHOTGUN", "LASERGUN", "SUMO"]:
			var detect_r = 245.0 if state == "ONESHOT" else 145.0
			for b in bullets:
				if b["owner"] != pid:
					var to_bot = bot["pos"] - b["pos"]
					var dist_b = to_bot.length()
					if dist_b < detect_r and b["dir"].dot(to_bot.normalized()) > 0.65:
						var side_sign = 1.0 if b["dir"].cross(to_bot) >= 0.0 else -1.0
						dodge_vec += b["dir"].orthogonal() * side_sign * (2.2 if state == "ONESHOT" else 1.2)

		if state == "ESCAPE":
			if bot["is_hunter"]:
				var best_d = 99999.0
				for oid in players.keys():
					if oid != pid and players[oid]["alive"]:
						var d = bot["pos"].distance_to(players[oid]["pos"])
						if d < best_d:
							best_d = d
							target_pos = players[oid]["pos"]
			else:
				for oid in players.keys():
					if players[oid]["is_hunter"] and players[oid]["alive"]:
						target_pos = bot["pos"] + (bot["pos"] - players[oid]["pos"]).normalized() * 260.0
						break

		elif state == "GLUTTON":
			var best_d = 99999.0
			for fd in foods:
				if fd["val"] > 0:
					var d = bot["pos"].distance_to(fd["pos"])
					if d < best_d:
						best_d = d
						target_pos = fd["pos"]

		elif state in ["BOMB", "POTATO"]:
			if bot["bomb"]:
				var best_d = 99999.0
				for oid in players.keys():
					if oid != pid and players[oid]["alive"]:
						var d = bot["pos"].distance_to(players[oid]["pos"])
						if d < best_d:
							best_d = d
							target_pos = players[oid]["pos"]
			else:
				for oid in players.keys():
					if players[oid]["bomb"]:
						target_pos = bot["pos"] + (bot["pos"] - players[oid]["pos"]).normalized() * 230.0
						break

		elif state == "SNOWBALL":
			var best_d = 99999.0
			var nearest_enemy = Vector2(640, 360)
			for oid in players.keys():
				if oid != pid and players[oid]["alive"] and players[oid]["stun"] <= 0 and players[oid]["shield"] <= 0:
					var d = bot["pos"].distance_to(players[oid]["pos"])
					if d < best_d:
						best_d = d
						nearest_enemy = players[oid]["pos"]
			if bot["snow_size"] < 26.0:
				target_pos = Vector2(640 + cos(global_time * 1.1 + pid * 2.1) * 380.0, 360 + sin(global_time * 1.4 + pid * 1.7) * 200.0)
			else:
				if best_d < 280.0:
					bot["last_dir"] = (nearest_enemy - bot["pos"]).normalized()
					should_shoot = true
					target_pos = bot["pos"] - bot["last_dir"] * 120.0
				else:
					target_pos = nearest_enemy

		elif state == "MONSTER":
			target_pos = Vector2(640 + cos(global_time * 1.1 + pid) * 360.0, 360 + sin(global_time * 1.3 + pid) * 200.0)
			if monster["state"] != "SLEEP" and bot["pos"].distance_to(monster["pos"]) < 180.0:
				target_pos = bot["pos"] + (bot["pos"] - monster["pos"]).normalized() * 210.0
			for oid in players.keys():
				if oid != pid and players[oid]["alive"] and bot["pos"].distance_to(players[oid]["pos"]) < 360.0:
					bot["last_dir"] = (players[oid]["pos"] - bot["pos"]).normalized()
					should_shoot = true

		elif state == "INVASION":
			var best_d = 99999.0
			for en in enemies:
				var d = bot["pos"].distance_to(en["pos"])
				if d < best_d:
					best_d = d
					target_pos = (bot["pos"] + (bot["pos"] - en["pos"]).normalized() * 190.0) if d < 285.0 else en["pos"]
					bot["last_dir"] = (en["pos"] - bot["pos"]).normalized()
					should_shoot = true

		elif state == "KING":
			target_pos = king_zone + Vector2(sin(global_time + pid) * 36.0, cos(global_time + pid) * 36.0)
			for oid in players.keys():
				if oid != pid and players[oid]["alive"] and bot["pos"].distance_to(players[oid]["pos"]) < 260.0:
					bot["last_dir"] = (players[oid]["pos"] - bot["pos"]).normalized()
					should_shoot = true

		elif state == "SOCCER":
			if ball.get("owner", -1) == pid:
				var goal_pt = Vector2(45, 360)
				target_pos = goal_pt
				if bot["pos"].distance_to(goal_pt) < 340.0:
					bot["last_dir"] = (goal_pt - bot["pos"]).normalized()
					should_shoot = true
			else:
				target_pos = ball["pos"]
				if bot["pos"].distance_to(ball["pos"]) < 95.0 and ball.get("owner", -1) != -1:
					bot["last_dir"] = (ball["pos"] - bot["pos"]).normalized()
					should_shoot = true

		elif state == "FLAG":
			if flag_carrier == pid:
				target_pos = Vector2(640 + cos(global_time * 1.4 + pid) * 400.0, 360 + sin(global_time * 1.7 + pid) * 210.0)
			elif flag_carrier == -1:
				target_pos = flag_pos
			elif players.has(flag_carrier):
				target_pos = players[flag_carrier]["pos"]
				if bot["pos"].distance_to(target_pos) < 350.0:
					bot["last_dir"] = (target_pos - bot["pos"]).normalized()
					should_shoot = true

		elif state in ["LASER", "MINES", "SUMO", "ONESHOT"]:
			target_pos = Vector2(640 + sin(global_time * 1.5 + pid * 1.3) * 300.0, 360 + cos(global_time * 1.2 + pid * 1.7) * 170.0)
			if state == "MINES":
				for mn in mines:
					if bot["pos"].distance_to(mn["pos"]) < 105.0:
						target_pos = bot["pos"] + (bot["pos"] - mn["pos"]).normalized() * 175.0
			for oid in players.keys():
				if oid != pid and players[oid]["alive"]:
					var dist_o = bot["pos"].distance_to(players[oid]["pos"])
					if state == "ONESHOT" and dist_o < 210.0:
						target_pos = bot["pos"] + (bot["pos"] - players[oid]["pos"]).normalized() * 220.0
					if dist_o < 420.0:
						bot["last_dir"] = (players[oid]["pos"] - bot["pos"]).normalized()
						should_shoot = true

		else:
			var best_d = 99999.0
			for c in crystals:
				var d = bot["pos"].distance_to(c)
				if d < best_d:
					best_d = d
					target_pos = c
			for oid in players.keys():
				if oid != pid and players[oid]["alive"] and bot["pos"].distance_to(players[oid]["pos"]) < 380.0:
					should_shoot = true
					bot["last_dir"] = (players[oid]["pos"] - bot["pos"]).normalized()

		var separation = Vector2.ZERO
		for oid in players.keys():
			if oid != pid and players[oid]["alive"]:
				var diff_p = bot["pos"] - players[oid]["pos"]
				var dist_p = diff_p.length()
				if dist_p < 68.0 and dist_p > 0.1:
					separation += diff_p.normalized() * ((68.0 - dist_p) / 68.0) * 1.8

		var edge_push = Vector2.ZERO
		var bx = bot["pos"].x
		var by = bot["pos"].y
		if bx < 115.0: edge_push.x += (115.0 - bx) / 75.0
		elif bx > 1165.0: edge_push.x -= (bx - 1165.0) / 75.0
		if by < 105.0: edge_push.y += (105.0 - by) / 65.0
		elif by > 615.0: edge_push.y -= (by - 615.0) / 65.0
		if edge_push.length() > 1.1:
			edge_push += (Vector2(640, 360) - bot["pos"]).normalized() * 0.9

		var move_v = (target_pos - bot["pos"])
		var desired_dir = move_v.normalized() if move_v.length() > 12.0 else Vector2.ZERO
		var final_dir = (desired_dir + dodge_vec + separation + edge_push) * diff_mult

		if final_dir.length() > 0.08:
			var dir = final_dir.normalized()
			if hits_wall(bot["pos"] + dir * 32.0, 20.0):
				var alt1 = dir.rotated(1.15)
				var alt2 = dir.rotated(-1.15)
				if not hits_wall(bot["pos"] + alt1 * 32.0, 20.0):
					dir = alt1
				elif not hits_wall(bot["pos"] + alt2 * 32.0, 20.0):
					dir = alt2
				else:
					dir = (Vector2(640, 360) - bot["pos"]).normalized()
			move_player(pid, dir.limit_length(1.0), delta)
		else:
			move_player(pid, Vector2.ZERO, delta)

		if should_shoot and bot["bot_cd"] <= 0:
			var cd_base = 0.42 if state == "ONESHOT" else randf_range(0.55, 0.95)
			bot["bot_cd"] = cd_base / max(0.6, diff_mult)
			server_action(pid)

func update_visual_fx(delta):
	for i in range(particles.size() - 1, -1, -1):
		var pt = particles[i]
		pt["pos"] += pt["vel"] * delta
		pt["vel"] *= 0.91
		pt["life"] -= delta
		if pt["life"] <= 0: particles.remove_at(i)
	for i in range(footprints.size() - 1, -1, -1):
		footprints[i]["life"] -= delta
		if footprints[i]["life"] <= 0: footprints.remove_at(i)
	for i in range(floating_texts.size() - 1, -1, -1):
		var ft = floating_texts[i]
		ft["pos"].y -= 38.0 * delta
		ft["life"] -= delta
		if ft["life"] <= 0: floating_texts.remove_at(i)
	for i in range(shockwaves.size() - 1, -1, -1):
		var sw = shockwaves[i]
		sw["radius"] = lerp(sw["radius"], sw["max_r"], delta * 12.0)
		sw["life"] -= delta
		if sw["life"] <= 0: shockwaves.remove_at(i)

@rpc("authority", "unreliable")
func spawn_fx(pos: Vector2, col: Color, count: int, shake: float, txt: String = "", sfx: String = "", wave_r: float = 0.0):
	shake_amount = max(shake_amount, shake)
	if sfx != "": play_sfx(sfx)
	if wave_r > 0:
		shockwaves.append({"pos": pos, "radius": 10.0, "max_r": wave_r, "color": col, "life": 0.35})
	for i in range(count):
		var ang = randf() * TAU
		var spd = randf_range(80.0, 340.0)
		particles.append({
			"pos": pos, "vel": Vector2.RIGHT.rotated(ang) * spd,
			"color": col, "life": randf_range(0.25, 0.55), "size": randf_range(3.0, 7.5)
		})
	if txt != "":
		floating_texts.append({"pos": pos + Vector2(-25, -35), "text": txt, "color": col, "life": 0.95})

@rpc("authority", "unreliable")
func sync_lobby(p_data, m_data, ip_str, cap_val, b_diff: int = BotDifficulty.NORMAL):
	players = p_data
	selected_mode = m_data
	max_lobby_players = cap_val
	bot_difficulty = b_diff
	host_ip_lbl.text = "IP: " + ip_str
	update_lobby_ui()

func update_lobby_ui():
	for m in all_modes:
		if m["id"] == selected_mode:
			mode_desc_lbl.text = m["name"] + ": " + m["desc"]
			break
	for mid in mode_btns.keys():
		var btn: Button = mode_btns[mid]
		if mid == selected_mode:
			style_button(btn, Color.GOLD)
			btn.add_theme_color_override("font_color", Color.GOLD)
		else:
			style_button(btn, Color(0.25, 0.35, 0.5))
			btn.add_theme_color_override("font_color", Color.WHITE)

	lobby_bot_diff_btn.text = "BOT ZORLUĞU: " + get_bot_difficulty_name()
	var cap_txt = "SINIRSIZ" if max_lobby_players == 0 else (str(max_lobby_players) + " KİŞİ")
	lobby_cap_btn.text = "KAPASİTE (%d/%s)" % [players.size(), cap_txt]

	var txt = ""
	var count = 0
	for pid in players.keys():
		count += 1
		if count > 14:
			txt += "... ve +%d oyuncu daha\n" % (players.size() - 14)
			break
		var p = players[pid]
		var r_tag = " [BOT]" if p["is_bot"] else (" ✓" if p["ready"] else " •")
		txt += "▸ " + p["name"] + r_tag + "\n"
	party_list_lbl.text = txt

@rpc("any_peer", "unreliable")
func rpc_move(target_pid: int, dir: Vector2, delta: float):
	if not is_host: return
	var sender = multiplayer.get_remote_sender_id()
	if target_pid == sender or target_pid == sender * 100 + 2:
		move_player(target_pid, dir, delta)

func move_player(id: int, dir: Vector2, delta: float):
	if not players.has(id) or not players[id]["alive"]: return
	var p = players[id]
	if p["stun"] > 0: return

	if hits_wall(p["pos"], 18.0):
		p["pos"] = push_out_of_walls(p["pos"], 22.0)

	var spd = 325.0 + p["bonus_spd"]
	if p["bomb"] or p["speed"] > 0: spd += 110.0
	if state == "ESCAPE" and p["is_hunter"]: spd += 85.0
	if state == "GLUTTON": spd = max(195.0, spd - (p["fat_scale"] - 1.0) * 55.0)
	if state == "TURBO": spd += 195.0
	if state == "FLAG" and flag_carrier == id: spd -= 35.0
	if state == "SOCCER" and ball.get("owner", -1) == id: spd -= 22.0

	var move_vec = dir * spd
	if state == "ICE":
		var cur_v = player_vels.get(id, Vector2.ZERO)
		cur_v = cur_v.lerp(move_vec, delta * 2.4)
		player_vels[id] = cur_v
		move_vec = cur_v

	if move_vec.length() >= 4.0:
		var step = move_vec * delta
		var try_x = Vector2(clamp(p["pos"].x + step.x, 40.0, 1240.0), p["pos"].y)
		if not hits_wall(try_x, 20.0):
			p["pos"].x = try_x.x
		elif state == "ICE":
			player_vels[id].x = 0.0

		var try_y = Vector2(p["pos"].x, clamp(p["pos"].y + step.y, 40.0, 680.0))
		if not hits_wall(try_y, 20.0):
			p["pos"].y = try_y.y
		elif state == "ICE":
			player_vels[id].y = 0.0

		p["walk_phase"] += delta * 18.0
		if int(p["walk_phase"]) % 3 == 0 and randf() < 0.35:
			footprints.append({"pos": p["pos"] + Vector2(0, 16), "life": 0.6})
		if dir.length() > 0.1:
			p["last_dir"] = dir.normalized()

	for other_id in players.keys():
		if other_id != id and players[other_id]["alive"]:
			var diff_o = p["pos"] - players[other_id]["pos"]
			var dist_o = diff_o.length()
			if dist_o < 34.0 and dist_o > 0.01:
				var push_sep = diff_o.normalized() * (34.0 - dist_o) * 0.5
				var sep_target = Vector2(clamp(p["pos"].x + push_sep.x, 40.0, 1240.0), clamp(p["pos"].y + push_sep.y, 40.0, 680.0))
				if not hits_wall(sep_target, 20.0):
					p["pos"] = sep_target

	if state == "ESCAPE" and p["is_hunter"]:
		for other_id in players.keys():
			if other_id != id and players[other_id]["alive"] and not players[other_id]["is_hunter"]:
				if p["pos"].distance_to(players[other_id]["pos"]) < 52.0:
					players[other_id]["alive"] = false
					p["score"] += 1
					trigger_fx(players[other_id]["pos"], Color.MAGENTA, 35, 16.0, "YAKALANDI!", "BOOM", 110.0)
					break

	if state == "GLUTTON":
		var eat_rad = 26.0 * p["fat_scale"]
		var growth_mult = get_glutton_growth_multiplier(p.get("is_bot", false))
		for fi in range(foods.size() - 1, -1, -1):
			var fd = foods[fi]
			if p["pos"].distance_to(fd["pos"]) < eat_rad:
				var gain_val = fd["val"] * (growth_mult if fd["val"] > 0 else 1.0)
				var gain_scale = fd["scale"] * (growth_mult if fd["scale"] > 0 else 1.0)
				p["score"] = max(0.0, p["score"] + gain_val)
				p["fat_scale"] = clamp(p["fat_scale"] + gain_scale, 0.75, 2.35)
				var msg = ("+%d KG!" % max(1, int(round(gain_val)))) if fd["val"] > 0 else "ACI BİBER! -15 KG"
				trigger_fx(fd["pos"], fd["col"], 14, 4.0, msg, ("COIN" if fd["val"] > 0 else "HIT"), 55.0)
				foods.remove_at(fi)
				spawn_glutton_food()
				break

	if state == "SNOWBALL":
		p["snow_size"] = min(38.0, max(10.0, p["snow_size"] + delta * 14.0))
		var sb_pos = p["pos"] + p["last_dir"] * (22.0 + p["snow_size"] * 0.6)
		for other_id in players.keys():
			if other_id != id and players[other_id]["alive"] and players[other_id]["stun"] <= 0:
				var op = players[other_id]
				if sb_pos.distance_to(op["pos"]) < (18.0 + p["snow_size"]) and op["shield"] <= 0:
					op["stun"] = 2.5
					op["shield"] = 4.0
					op["snow_size"] = 0.0
					p["snow_size"] = 0.0
					trigger_fx(op["pos"], Color.WHITE, 22, 10.0, "SERSEMLEDİ!", "HIT", 85.0)
					break

	if state == "MONSTER":
		for ni in range(nitros.size() - 1, -1, -1):
			if p["pos"].distance_to(nitros[ni]["pos"]) < 32.0:
				var npos = nitros[ni]["pos"]
				nitros.remove_at(ni)
				explode_rect_hazard(npos, Color.CYAN, "NİTRO PATLADI!", 175.0, 65)
				break

	if state == "SOCCER" and p.get("pass_cd", 0.0) <= 0.0:
		var cur_owner = ball.get("owner", -1)
		if cur_owner == -1 and p["pos"].distance_to(ball["pos"]) < 42.0:
			ball["owner"] = id
			ball["vel"] = Vector2.ZERO
			ball["stuck_timer"] = 0.0
			trigger_fx(ball["pos"], Color.WHITE, 8, 2.0, "TOP KONTROLDE!", "COIN", 40.0)
		elif cur_owner != -1 and cur_owner != id and players.has(cur_owner):
			var owner_p = players[cur_owner]
			if owner_p.get("pass_cd", 0.0) <= 0.0 and p["pos"].distance_to(ball["pos"]) < 44.0:
				owner_p["pass_cd"] = 1.1
				ball["owner"] = id
				ball["vel"] = Vector2.ZERO
				ball["stuck_timer"] = 0.0
				trigger_fx(ball["pos"], Color.GOLD, 14, 5.0, "TOP ÇALINDI!", "HIT", 60.0)

	if p.get("pad_cd", 0.0) <= 0.0:
		for bp in boost_pads:
			if p["pos"].distance_to(bp["pos"]) < 36.0:
				var pad_dir: Vector2 = bp["dir"].normalized()
				var step_pos = p["pos"]
				for _s in range(18):
					var next_p = Vector2(clamp(step_pos.x + pad_dir.x * 10.0, 40.0, 1240.0), clamp(step_pos.y + pad_dir.y * 10.0, 40.0, 680.0))
					if hits_wall(next_p, 20.0):
						break
					step_pos = next_p
				p["pos"] = step_pos
				p["last_dir"] = pad_dir
				p["pad_cd"] = 0.45
				trigger_fx(p["pos"], Color.CYAN, 12, 4.0, "TURBO!", "COIN", 60.0)
				break

	if state in ["BOMB", "POTATO"] and p["bomb"] and p.get("pass_cd", 0.0) <= 0.0:
		for other_id in players.keys():
			if other_id != id and players[other_id]["alive"] and players[other_id].get("pass_cd", 0.0) <= 0.0:
				if p["pos"].distance_to(players[other_id]["pos"]) < 44.0:
					p["bomb"] = false
					p["pass_cd"] = 1.25
					players[other_id]["bomb"] = true
					players[other_id]["pass_cd"] = 1.25
					var bounce = p["pos"] - p["last_dir"] * 55.0
					if not hits_wall(bounce, 20.0):
						p["pos"] = bounce
					var pass_txt = "PATATES GEÇTİ!" if state == "POTATO" else "BOMBA GEÇTİ!"
					trigger_fx(players[other_id]["pos"], Color.RED, 18, 9.0, pass_txt, "HIT", 75.0)
					break

func push_out_of_walls(pt: Vector2, rad: float) -> Vector2:
	for r in range(8, 120, 8):
		for ang_i in range(16):
			var test_pt = pt + Vector2.RIGHT.rotated(ang_i * TAU / 16.0) * r
			test_pt.x = clamp(test_pt.x, 40, 1240)
			test_pt.y = clamp(test_pt.y, 40, 680)
			if not hits_wall(test_pt, rad):
				return test_pt
	return Vector2(640, 360)

func trigger_fx(pos: Vector2, col: Color, cnt: int, shk: float, txt: String = "", sfx: String = "", wave_r: float = 0.0):
	spawn_fx(pos, col, cnt, shk, txt, sfx, wave_r)
	if session_type == "NET" and is_host:
		rpc("spawn_fx", pos, col, cnt, shk, txt, sfx, wave_r)

func hits_wall(pt: Vector2, rad: float) -> bool:
	for w in walls:
		if w.grow(rad).has_point(pt): return true
	return false

func try_action(local_slot: int = 1):
	if session_type == "LOCAL_COUCH":
		if local_cds[local_slot] > 0: return
		local_cds[local_slot] = 0.22 if state == "TURBO" else 0.30
		if state != "SOCCER": muzzle_flashes[local_slot] = 0.08
		server_action(local_slot)
		return

	if session_type == "NET" and net_dual_player:
		if local_cds[local_slot] > 0: return
		local_cds[local_slot] = 0.22 if state == "TURBO" else 0.30
		var target_id = get_net_player_id(local_slot)
		if state != "SOCCER": muzzle_flashes[target_id] = 0.08
		if is_host: server_action(target_id)
		else: rpc_id(1, "rpc_action", target_id)
		return

	if session_type == "WEB_ONLINE" and not is_host:
		if shoot_cd > 0: return
		shoot_cd = 0.22 if state == "TURBO" else 0.30
		if state != "SOCCER": muzzle_flashes[my_id] = 0.08
		WebOnlineBridge.send_client_input({"kind": "FIRE", "pressed": true})
		get_tree().create_timer(0.12).timeout.connect(func():
			WebOnlineBridge.send_client_input({"kind": "FIRE", "pressed": false})
		)
		return

	if shoot_cd > 0: return
	shoot_cd = 0.22 if state == "TURBO" else 0.30
	if state != "SOCCER": muzzle_flashes[my_id] = 0.08
	if is_host: server_action(1)
	else: rpc_id(1, "rpc_action", my_id)

@rpc("any_peer", "reliable")
func rpc_action(target_pid: int):
	if not is_host: return
	var sender = multiplayer.get_remote_sender_id()
	if target_pid == sender or target_pid == sender * 100 + 2:
		server_action(target_pid)

func server_action(id: int):
	if not players.has(id) or not players[id]["alive"]: return
	var p = players[id]
	if p["stun"] > 0: return

	if state == "SOCCER":
		if ball.get("owner", -1) == id:
			ball["owner"] = -1
			p["pass_cd"] = 0.45
			ball["pos"] = p["pos"] + p["last_dir"] * 34.0
			ball["vel"] = p["last_dir"] * 780.0
			ball["stuck_timer"] = 0.0
			trigger_fx(ball["pos"], Color.WHITE, 14, 5.0, "ŞUT!", "HIT", 60.0)
		else:
			server_dash(id)
			var cur_owner = ball.get("owner", -1)
			if p["pos"].distance_to(ball["pos"]) < 62.0:
				if cur_owner != -1 and cur_owner != id and players.has(cur_owner):
					players[cur_owner]["pass_cd"] = 1.2
				ball["owner"] = id
				ball["vel"] = Vector2.ZERO
				ball["stuck_timer"] = 0.0
				trigger_fx(ball["pos"], Color.GOLD, 14, 5.0, "TOP ÇALINDI!", "COIN", 60.0)
		return

	if state in ["ESCAPE", "POTATO", "GLUTTON"]:
		server_dash(id)
		return

	if state == "SNOWBALL":
		var sz = max(12.0, p["snow_size"])
		p["snow_size"] = 0.0
		snowballs.append({
			"owner": id,
			"pos": p["pos"] + p["last_dir"] * (24.0 + sz * 0.5),
			"dir": p["last_dir"],
			"radius": sz,
			"life": 1.8
		})
		trigger_fx(p["pos"] + p["last_dir"] * 28.0, Color.WHITE, 6, 2.0, "", "SHOOT")
		return

	muzzle_flashes[id] = 0.08
	var dirs = [p["last_dir"]]
	if p["triple"] > 0 or state == "SHOTGUN":
		dirs.append(p["last_dir"].rotated(0.25))
		dirs.append(p["last_dir"].rotated(-0.25))
	var is_lz = (p["laser_gun"] > 0 or state == "LASERGUN")
	var b_spd = (1150.0 if is_lz else 700.0) * (1.45 if state == "TURBO" else 1.0)
	var b_dmg = 999 if state == "ONESHOT" else (0 if state == "SUMO" else (50 if is_lz else 25))
	trigger_fx(p["pos"] + p["last_dir"] * 28.0, Color.YELLOW, 3, 1.5, "", ("LASER" if is_lz else "SHOOT"))
	for d in dirs:
		bullets.append({
			"owner": id, "pos": p["pos"] + d * 28.0, "dir": d,
			"life": 1.4, "speed": b_spd, "dmg": b_dmg, "laser": is_lz
		})

func try_dash(p_idx: int = 1):
	if dash_cd > 0: return
	dash_cd = 0.5 if state == "TURBO" else 1.1
	if session_type == "WEB_ONLINE" and not is_host:
		WebOnlineBridge.send_client_input({"kind": "DASH", "pressed": true})
		get_tree().create_timer(0.12).timeout.connect(func():
			WebOnlineBridge.send_client_input({"kind": "DASH", "pressed": false})
		)
		return
	if is_host: server_dash(p_idx)
	else: rpc_id(1, "rpc_dash")

@rpc("any_peer", "reliable")
func rpc_dash():
	if is_host: server_dash(multiplayer.get_remote_sender_id())

func server_dash(id: int):
	if not players.has(id) or not players[id]["alive"]: return
	var p = players[id]
	if p["stun"] > 0: return
	var step_pos = p["pos"]
	for _i in range(13):
		var next_p = Vector2(clamp(step_pos.x + p["last_dir"].x * 10.0, 40.0, 1240.0), clamp(step_pos.y + p["last_dir"].y * 10.0, 40.0, 680.0))
		if hits_wall(next_p, 20.0):
			break
		step_pos = next_p
	if step_pos.distance_to(p["pos"]) > 10.0:
		trigger_fx(p["pos"], p["color"], 10, 2.5, "", "SHOOT")
		p["pos"] = step_pos

func explode_barrel(b_pos: Vector2):
	trigger_fx(b_pos, Color.ORANGE_RED, 45, 22.0, "TNT PATLADI!", "BOOM", 165.0)
	for pid in players.keys():
		var pl = players[pid]
		if pl["alive"] and pl["pos"].distance_to(b_pos) < 150.0:
			var push = (pl["pos"] - b_pos).normalized() * 140.0
			var target = Vector2(clamp(pl["pos"].x + push.x, 40, 1240), clamp(pl["pos"].y + push.y, 40, 680))
			if not hits_wall(target, 20.0):
				pl["pos"] = target
			if pl["shield"] <= 0 and state in ["ARENA", "INVASION", "ICE", "DARK", "TURBO", "SHOTGUN", "LASERGUN", "MONSTER"]:
				pl["hp"] -= 45
				if pl["hp"] <= 0 and state == "MONSTER":
					pl["alive"] = false
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i]["pos"].distance_to(b_pos) < 160.0:
			enemies[i]["hp"] -= 100
			if enemies[i]["hp"] <= 0:
				enemies.remove_at(i)

func explode_rect_hazard(h_pos: Vector2, col: Color, title: String, rad: float, dmg: int):
	trigger_fx(h_pos, col, 48, 22.0, title, "BOOM", rad)
	for pid in players.keys():
		var pl = players[pid]
		if pl["alive"] and pl["pos"].distance_to(h_pos) < rad:
			var push = (pl["pos"] - h_pos).normalized() * 165.0
			var target = Vector2(clamp(pl["pos"].x + push.x, 40, 1240), clamp(pl["pos"].y + push.y, 40, 680))
			if not hits_wall(target, 20.0):
				pl["pos"] = target
			if pl["shield"] <= 0:
				pl["hp"] -= dmg
				if pl["hp"] <= 0:
					pl["alive"] = false
					trigger_fx(pl["pos"], Color.RED, 30, 14.0, "ELENDİ!", "BOOM", 90.0)

func update_server_logic(delta: float):
	if winner_lbl.text != "":
		round_timer -= delta
		if round_timer <= 0:
			if session_type == "NET": rpc("client_back_lobby")
			elif session_type == "WEB_ONLINE": WebOnlineBridge.send_host_sync({"kind": "BACK_LOBBY"})
			back_lobby_local()
		return

	for pid in players.keys():
		var p = players[pid]
		p["shield"] = max(0.0, p["shield"] - delta)
		p["stun"] = max(0.0, p["stun"] - delta)
		p["pass_cd"] = max(0.0, p.get("pass_cd", 0.0) - delta)
		p["flag_cd"] = max(0.0, p.get("flag_cd", 0.0) - delta)
		p["pad_cd"] = max(0.0, p.get("pad_cd", 0.0) - delta)
		if state != "SHOTGUN": p["triple"] = max(0.0, p["triple"] - delta)
		if state != "TURBO": p["speed"] = max(0.0, p["speed"] - delta)
		if state != "LASERGUN": p["laser_gun"] = max(0.0, p["laser_gun"] - delta)

	if state == "ESCAPE":
		round_timer -= delta
		var runners_alive = 0
		var hunter_name = "Canavar"
		var hunter_id = -1
		for pid in players.keys():
			if players[pid]["is_hunter"]:
				hunter_name = players[pid]["name"]
				hunter_id = pid
			elif players[pid]["alive"]:
				runners_alive += 1
				players[pid]["score"] += delta * 5.0
		if runners_alive == 0 and players.size() > 1:
			end_round("CANAVAR HERKESİ YAKALADI: " + hunter_name + "!", hunter_id == my_id)
		elif round_timer <= 0:
			end_round("KAÇANLAR HAYATTA KALDI! ZAFER!", not players.get(my_id, {}).get("is_hunter", false))
		return

	if state == "GLUTTON":
		round_timer -= delta
		food_spawn_timer -= delta
		if food_spawn_timer <= 0 and foods.size() < 16:
			food_spawn_timer = 0.55
			spawn_glutton_food()
		if round_timer <= 0:
			declare_high_score_winner()
		return

	if state == "SNOWBALL":
		for i in range(snowballs.size() - 1, -1, -1):
			var sb = snowballs[i]
			sb["pos"] += sb["dir"] * 640.0 * delta
			sb["life"] -= delta
			if sb["life"] <= 0 or hits_wall(sb["pos"], sb["radius"] * 0.6):
				trigger_fx(sb["pos"], Color.WHITE, 14, 4.0, "", "HIT")
				snowballs.remove_at(i)
				continue
			for pid in players.keys():
				var pl = players[pid]
				if pid != sb["owner"] and pl["alive"] and pl["pos"].distance_to(sb["pos"]) < (18.0 + sb["radius"]):
					var size_ratio = clamp((sb["radius"] - 10.0) / 28.0, 0.0, 1.0)
					var push_force = lerp(85.0, 720.0, size_ratio * size_ratio)
					var steps = int(max(1.0, push_force / 15.0))
					var step_v = sb["dir"] * (push_force / float(steps))
					for _st in range(steps):
						var next_p = pl["pos"] + step_v
						if hits_wall(next_p, 18.0):
							break
						pl["pos"] = next_p
					pl["stun"] = lerp(0.4, 2.2, size_ratio)
					var hit_lbl = "DEV KARTOPU!" if size_ratio > 0.7 else ("FIRLATILDI!" if size_ratio > 0.35 else "İTİLDİ!")
					trigger_fx(pl["pos"], Color.CYAN, 20, 4.0 + size_ratio * 10.0, hit_lbl, "HIT", 50.0 + size_ratio * 50.0)
					if pl["pos"].x < 24.0 or pl["pos"].x > 1256.0 or pl["pos"].y < 24.0 or pl["pos"].y > 696.0:
						pl["alive"] = false
						trigger_fx(pl["pos"], Color.RED, 35, 16.0, "AŞAĞI FIRLATILDI!", "BOOM", 100.0)
					snowballs.remove_at(i)
					break
		check_last_standing_only()
		return

	if state == "MONSTER":
		for ti in range(tnts.size() - 1, -1, -1):
			if tnts[ti]["timer"] > 0.0:
				tnts[ti]["timer"] -= delta
				if tnts[ti]["timer"] <= 0.0:
					var tpos = tnts[ti]["pos"]
					tnts.remove_at(ti)
					explode_rect_hazard(tpos, Color.ORANGE_RED, "TNT PATLADI!", 175.0, 75)

		if monster["state"] == "SPIRAL":
			monster["angle"] += delta * 2.5
			monster["radius"] += delta * 82.0
			monster["spin"] += delta * 14.0
			monster["pos"] = monster["home"] + Vector2.RIGHT.rotated(monster["angle"]) * monster["radius"]
			if monster["radius"] >= 330.0:
				monster["state"] = "RETURN"
		elif monster["state"] == "RETURN":
			monster["spin"] += delta * 8.0
			var to_home = monster["home"] - monster["pos"]
			if to_home.length() < 12.0:
				monster["pos"] = monster["home"]
				monster["radius"] = 0.0
				monster["state"] = "SLEEP"
			else:
				monster["pos"] += to_home.normalized() * 240.0 * delta

		if monster["state"] != "SLEEP":
			for pid in players.keys():
				var pl = players[pid]
				if pl["alive"] and pl["pos"].distance_to(monster["pos"]) < 48.0:
					if pl["shield"] <= 0:
						pl["hp"] -= 40
						var push_dir = (pl["pos"] - monster["pos"]).normalized()
						if push_dir.length() < 0.1: push_dir = Vector2.RIGHT
						var knock_pos = Vector2(clamp(pl["pos"].x + push_dir.x * 130.0, 40, 1240), clamp(pl["pos"].y + push_dir.y * 130.0, 40, 680))
						if not hits_wall(knock_pos, 20.0):
							pl["pos"] = knock_pos
						if pl["hp"] <= 0:
							pl["alive"] = false
							trigger_fx(pl["pos"], Color.RED, 38, 18.0, "ELENDİ!", "BOOM", 110.0)
						else:
							trigger_fx(pl["pos"], Color.MAGENTA, 22, 12.0, "-40 CAN!", "HIT", 80.0)

	for i in range(bullets.size() - 1, -1, -1):
		var b = bullets[i]
		b["pos"] += b["dir"] * b["speed"] * delta
		b["life"] -= delta
		var hit_something = false

		if b["life"] <= 0 or (not b["laser"] and hits_wall(b["pos"], 5.0)):
			if not b["laser"]: trigger_fx(b["pos"], Color.YELLOW, 5, 1.5)
			bullets.remove_at(i)
			continue

		if state == "MONSTER" and b["pos"].distance_to(monster["pos"]) < 40.0:
			if monster["state"] == "SLEEP":
				monster["state"] = "SPIRAL"
				monster["angle"] = randf() * TAU
				monster["radius"] = 15.0
				monster_banner_timer = 2.6
				trigger_fx(monster["pos"], Color.MAGENTA, 35, 18.0, "O C UYANDI!", "BOOM", 150.0)
			bullets.remove_at(i)
			continue

		if state == "MONSTER":
			for ti in range(tnts.size()):
				if tnts[ti]["pos"].distance_to(b["pos"]) < 24.0:
					if tnts[ti]["timer"] < 0.0:
						tnts[ti]["timer"] = 3.0
						trigger_fx(tnts[ti]["pos"], Color.YELLOW, 8, 3.0, "3 SN!", "BEEP")
					hit_something = true
					break
			if hit_something:
				bullets.remove_at(i)
				continue

			for ni in range(nitros.size() - 1, -1, -1):
				if nitros[ni]["pos"].distance_to(b["pos"]) < 24.0:
					var npos = nitros[ni]["pos"]
					nitros.remove_at(ni)
					explode_rect_hazard(npos, Color.CYAN, "NİTRO PATLADI!", 175.0, 65)
					hit_something = true
					break
			if hit_something:
				bullets.remove_at(i)
				continue

		for bi in range(barrels.size() - 1, -1, -1):
			if barrels[bi]["pos"].distance_to(b["pos"]) < 24.0:
				var bp = barrels[bi]["pos"]
				barrels.remove_at(bi)
				if state == "MONSTER":
					trigger_fx(bp, Color.SANDY_BROWN, 18, 5.0, "VARİL YOK OLDU!", "HIT")
				else:
					explode_barrel(bp)
				hit_something = true
				break
		if hit_something and not b["laser"]:
			bullets.remove_at(i)
			continue

		for ci in range(crates.size() - 1, -1, -1):
			if crates[ci]["pos"].distance_to(b["pos"]) < 25.0:
				crates[ci]["hp"] -= max(25, b["dmg"])
				trigger_fx(crates[ci]["pos"], Color.SANDY_BROWN, 8, 3.0, "", "HIT")
				if crates[ci]["hp"] <= 0:
					var cp = crates[ci]["pos"]
					crates.remove_at(ci)
					trigger_fx(cp, Color.GOLD, 16, 6.0, "KUTU KIRILDI!", "COIN")
					if state in CRYSTAL_MODES and randf() >= 0.55 and crystals.size() < 8:
						crystals.append(cp)
					else:
						var types = ["TRIPLE", "SHIELD", "SPEED", "LASER_GUN", "HEAL"]
						powerups.append({"pos": cp, "type": types[randi() % types.size()]})
				hit_something = true
				break
		if hit_something and not b["laser"]:
			bullets.remove_at(i)
			continue

		if state == "INVASION":
			for ei in range(enemies.size() - 1, -1, -1):
				var en = enemies[ei]
				if en["pos"].distance_to(b["pos"]) < 25.0:
					en["hp"] -= max(25, b["dmg"])
					en["pos"] += b["dir"] * 35.0
					trigger_fx(en["pos"], Color.ORANGE, 8, 3.0, "-" + str(max(25, b["dmg"])), "HIT")
					if en["hp"] <= 0:
						if players.has(b["owner"]): players[b["owner"]]["score"] += 10
						trigger_fx(en["pos"], Color.RED, 22, 9.0, "+10 PUAN", "BOOM", 65.0)
						if randf() < 0.25:
							var types = ["TRIPLE", "SHIELD", "SPEED", "LASER_GUN", "HEAL"]
							powerups.append({"pos": en["pos"], "type": types[randi() % types.size()]})
						enemies.remove_at(ei)
					hit_something = true
					break
			if hit_something and not b["laser"]:
				bullets.remove_at(i)
				continue

		for pid in players.keys():
			var pl = players[pid]
			if pid != b["owner"] and pl["alive"] and pl["pos"].distance_to(b["pos"]) < 26.0:
				var kb_dist = 310.0 if state == "SUMO" else 95.0
				if state == "SUMO":
					var steps_s = 16
					var step_s = b["dir"] * (kb_dist / float(steps_s))
					for _ss in range(steps_s):
						var nxt = pl["pos"] + step_s
						if hits_wall(nxt, 20.0):
							break
						pl["pos"] = nxt
				else:
					var kb_target = Vector2(clamp(pl["pos"].x + b["dir"].x * kb_dist, 40, 1240), clamp(pl["pos"].y + b["dir"].y * kb_dist, 40, 680))
					if not hits_wall(kb_target, 20.0):
						pl["pos"] = kb_target

				if pl["shield"] > 0:
					trigger_fx(pl["pos"], Color.DODGER_BLUE, 10, 4.0, "KALKAN!", "HIT")
				else:
					if state == "FLAG" and flag_carrier == pid:
						flag_carrier = -1
						flag_pos = pl["pos"]
						pl["flag_cd"] = 1.4
						trigger_fx(flag_pos, Color.GOLD, 18, 8.0, "BAYRAK DÜŞTÜ!", "BOOM", 70.0)
					if state == "ONESHOT":
						pl["alive"] = false
						trigger_fx(pl["pos"], Color.RED, 35, 16.0, "TEK MERMİ!", "BOOM", 100.0)
					elif state == "MONSTER":
						trigger_fx(pl["pos"], Color.ORANGE, 12, 6.0, "-" + str(b["dmg"]), "HIT")
						pl["hp"] -= b["dmg"]
						if pl["hp"] <= 0:
							pl["alive"] = false
							trigger_fx(pl["pos"], Color.RED, 30, 15.0, "ELENDİ!", "BOOM", 90.0)
					elif state in CRYSTAL_MODES:
						trigger_fx(pl["pos"], Color.ORANGE, 12, 6.0, "-" + str(b["dmg"]), "HIT")
						pl["hp"] -= b["dmg"]
						if pl["hp"] <= 0:
							pl["alive"] = false
							trigger_fx(pl["pos"], Color.RED, 30, 15.0, "ELENDİ!", "BOOM", 90.0)
							pl["hp"] = pl["max_hp"]
							pl["pos"] = find_free_spot(22.0)
							if pl["score"] > 0:
								pl["score"] -= 1
								spawn_crystal()
					elif state == "SUMO":
						trigger_fx(pl["pos"], Color.ORANGE, 14, 7.0, "UÇURULDU!", "HIT", 60.0)
					else:
						trigger_fx(pl["pos"], Color.ORANGE, 12, 6.0, "İTİLDİ!", "HIT")
				bullets.remove_at(i)
				break

	for i in range(powerups.size() - 1, -1, -1):
		var pw = powerups[i]
		for pid in players.keys():
			if players[pid]["alive"] and players[pid]["pos"].distance_to(pw["pos"]) < 34.0:
				var label_map = {"TRIPLE": "POMPALI!", "SHIELD": "KALKAN!", "SPEED": "SÜPER HIZ!", "LASER_GUN": "LAZER!", "HEAL": "+50 CAN!"}
				if pw["type"] == "TRIPLE": players[pid]["triple"] = 10.0
				elif pw["type"] == "SHIELD": players[pid]["shield"] = 10.0
				elif pw["type"] == "SPEED": players[pid]["speed"] = 10.0
				elif pw["type"] == "LASER_GUN": players[pid]["laser_gun"] = 10.0
				elif pw["type"] == "HEAL": players[pid]["hp"] = min(players[pid]["max_hp"], players[pid]["hp"] + 50)
				trigger_fx(pw["pos"], Color.LIME, 14, 5.0, label_map[pw["type"]], "COIN", 55.0)
				powerups.remove_at(i)
				spawn_powerup()
				break

	if state == "MONSTER":
		if powerups.size() < 3 and randf() < delta * 0.45:
			powerups.append({"pos": find_free_spot(26.0), "type": "HEAL"})
		check_last_standing_only()
		return

	if state == "INVASION":
		wave_spawn_cd -= delta
		if wave_spawn_cd <= 0:
			wave_spawn_cd = max(0.85, 2.5 - wave_num * 0.15)
			var e_pos = Vector2(40, 40)
			for _attempt in range(12):
				var side = randi() % 4
				var cand = Vector2(40, randf_range(60, 660)) if side == 0 else (Vector2(1240, randf_range(60, 660)) if side == 1 else (Vector2(randf_range(60, 1220), 40) if side == 2 else Vector2(randf_range(60, 1220), 680)))
				var safe_dist = true
				for pid in players.keys():
					if players[pid]["alive"] and players[pid]["pos"].distance_to(cand) < 280.0:
						safe_dist = false
						break
				e_pos = cand
				if safe_dist:
					break
			var is_boss = (randf() < 0.18 and wave_num >= 2)
			enemies.append({
				"pos": e_pos,
				"hp": (120 if is_boss else 40 + wave_num * 10),
				"max_hp": (120 if is_boss else 40 + wave_num * 10),
				"speed": (110.0 if is_boss else 148.0 + wave_num * 7.0),
				"boss": is_boss
			})
		round_timer -= delta
		if round_timer <= 55.0 and wave_num == 1: wave_num = 2
		elif round_timer <= 35.0 and wave_num == 2: wave_num = 3
		elif round_timer <= 15.0 and wave_num == 3: wave_num = 4

		for en in enemies:
			var target_p = null
			var best_d = 99999.0
			for pid in players.keys():
				if players[pid]["alive"]:
					var d = en["pos"].distance_to(players[pid]["pos"])
					if d < best_d:
						best_d = d
						target_p = players[pid]
			if target_p != null:
				var edir = (target_p["pos"] - en["pos"]).normalized()
				en["pos"] += edir * en["speed"] * delta
				if best_d < 36.0 and target_p["shield"] <= 0:
					target_p["hp"] -= 24.0 * delta
					if target_p["hp"] <= 0:
						target_p["alive"] = false
						trigger_fx(target_p["pos"], Color.RED, 30, 14.0, "DÜŞTÜ!", "BOOM", 80.0)
		var any_alive = false
		for pid in players.keys():
			if players[pid]["alive"]: any_alive = true
		if not any_alive:
			end_round("ZOMBİLER KAZANDI! (Dalga " + str(wave_num) + ")", false)
		elif round_timer <= 0:
			end_round("HAYATTA KALDINIZ! ZAFER!", true)

	elif state in ["BOMB", "POTATO"]:
		bomb_timer -= delta
		var cur_sec = int(ceil(bomb_timer))
		if cur_sec <= 5 and cur_sec != last_beep_sec and cur_sec > 0:
			last_beep_sec = cur_sec
			trigger_fx(Vector2(640, 360), Color.RED, 0, 2.0, "", "BEEP")
		if bomb_timer <= 0:
			for pid in players.keys():
				if players[pid]["bomb"]:
					var boom_txt = "PATATES YANDI!" if state == "POTATO" else "GÜM!"
					trigger_fx(players[pid]["pos"], Color.RED, 45, 22.0, boom_txt, "BOOM", 150.0)
					players[pid]["alive"] = false
					players[pid]["bomb"] = false
			check_last_standing_or_next_bomb()

	elif state in CRYSTAL_MODES:
		round_timer -= delta
		for i in range(crystals.size() - 1, -1, -1):
			for pid in players.keys():
				if players[pid]["alive"] and players[pid]["pos"].distance_to(crystals[i]) < 32.0:
					players[pid]["score"] += 1
					var pick_txt = "+1 TAVUK!" if state == "TURBO" else "+1 ELMAS"
					var pick_col = Color.ORANGE if state == "TURBO" else Color.CYAN
					trigger_fx(crystals[i], pick_col, 12, 3.0, pick_txt, "COIN", 45.0)
					crystals.remove_at(i)
					spawn_crystal()
					break
		if round_timer <= 0: declare_high_score_winner()

	elif state == "KING":
		round_timer -= delta
		king_move_timer -= delta
		if king_move_timer <= 0:
			king_zone = Vector2(randf_range(240, 1040), randf_range(190, 530))
			king_move_timer = 8.0
			trigger_fx(king_zone, Color.GOLD, 18, 6.0, "YENİ BÖLGE!", "COIN", 100.0)
		var inside_ids = []
		for pid in players.keys():
			if players[pid]["alive"] and players[pid]["pos"].distance_to(king_zone) < 100.0:
				inside_ids.append(pid)
		king_contested = inside_ids.size() > 1
		if inside_ids.size() == 1:
			players[inside_ids[0]]["score"] += delta * 12.0
		if round_timer <= 0: declare_high_score_winner()

	elif state == "LASER":
		laser_spawn_timer -= delta
		if laser_spawn_timer <= 0:
			laser_spawn_timer = 1.55
			var horiz = randf() > 0.5
			var l_pos = Vector2(0, randf_range(80, 640)) if horiz else Vector2(randf_range(100, 1180), 0)
			var l_dir = Vector2.RIGHT if horiz else Vector2.DOWN
			lasers.append({"pos": l_pos, "dir": l_dir, "warn": 1.15, "active": 0.45})
		for i in range(lasers.size() - 1, -1, -1):
			var lz = lasers[i]
			if lz["warn"] > 0:
				lz["warn"] -= delta
				if lz["warn"] <= 0:
					trigger_fx(lz["pos"] + lz["dir"] * 600.0, Color.RED, 15, 10.0, "", "LASER")
			else:
				lz["active"] -= delta
				for pid in players.keys():
					var p = players[pid]
					if p["alive"]:
						var dist = abs(p["pos"].y - lz["pos"].y) if lz["dir"].x > 0 else abs(p["pos"].x - lz["pos"].x)
						if dist < 24.0:
							p["alive"] = false
							trigger_fx(p["pos"], Color.RED, 35, 16.0, "LAZERLE ELENDİ!", "BOOM", 100.0)
				if lz["active"] <= 0: lasers.remove_at(i)
		check_last_standing_only()

	elif state == "ONESHOT":
		check_last_standing_only()

	elif state == "SOCCER":
		round_timer -= delta
		var b_own = ball.get("owner", -1)
		if b_own != -1 and players.has(b_own) and players[b_own]["alive"]:
			var op = players[b_own]
			ball["pos"] = op["pos"] + op["last_dir"] * 30.0
			ball["vel"] = Vector2.ZERO
			ball["stuck_timer"] = 0.0
		else:
			ball["owner"] = -1
			if ball["vel"].length() > 860.0:
				ball["vel"] = ball["vel"].normalized() * 860.0
			ball["pos"] += ball["vel"] * delta
			ball["vel"] *= 0.965
			if hits_wall(ball["pos"], 18.0):
				var to_center_w = (Vector2(640, 360) - ball["pos"]).normalized()
				ball["vel"] = -ball["vel"] * 0.72 + to_center_w * 110.0
				ball["pos"] += to_center_w * 16.0

			var near_x_edge = ball["pos"].x < 95.0 or ball["pos"].x > 1185.0
			var near_y_edge = ball["pos"].y < 95.0 or ball["pos"].y > 625.0
			if near_x_edge and near_y_edge:
				ball["stuck_timer"] = ball.get("stuck_timer", 0.0) + delta
				if ball["stuck_timer"] >= 0.45:
					var rescue_dir = (Vector2(640, 360) - ball["pos"]).normalized()
					ball["pos"] += rescue_dir * 42.0
					ball["vel"] = rescue_dir * 320.0
					ball["stuck_timer"] = 0.0
			else:
				ball["stuck_timer"] = 0.0

		if ball["pos"].y < 45.0:
			ball["pos"].y = 45.0
			ball["vel"].y = abs(ball["vel"].y) * 0.85
			if ball["pos"].x < 95.0 or ball["pos"].x > 1185.0:
				ball["vel"].x += (140.0 if ball["pos"].x < 95.0 else -140.0)
		elif ball["pos"].y > 675.0:
			ball["pos"].y = 675.0
			ball["vel"].y = -abs(ball["vel"].y) * 0.85
			if ball["pos"].x < 95.0 or ball["pos"].x > 1185.0:
				ball["vel"].x += (140.0 if ball["pos"].x < 95.0 else -140.0)

		if ball["pos"].y > 250.0 and ball["pos"].y < 470.0:
			if ball["pos"].x < 45.0:
				for pid in players.keys():
					if players[pid]["pos"].x >= 640.0 or players[pid]["is_bot"]:
						players[pid]["score"] += 1
				trigger_fx(ball["pos"], Color.ORANGE, 40, 18.0, "GOOOOL!", "COIN", 140.0)
				ball = {"pos": Vector2(640, 360), "vel": Vector2.ZERO, "owner": -1, "cd": 0.0, "stuck_timer": 0.0}
			elif ball["pos"].x > 1235.0:
				for pid in players.keys():
					if players[pid]["pos"].x < 640.0 and not players[pid]["is_bot"]:
						players[pid]["score"] += 1
				trigger_fx(ball["pos"], Color.CYAN, 40, 18.0, "GOOOOL!", "COIN", 140.0)
				ball = {"pos": Vector2(640, 360), "vel": Vector2.ZERO, "owner": -1, "cd": 0.0, "stuck_timer": 0.0}
		else:
			if ball["pos"].x < 45.0:
				ball["pos"].x = 45.0
				ball["vel"].x = abs(ball["vel"].x) * 0.85
				if ball["pos"].y < 95.0 or ball["pos"].y > 625.0:
					ball["vel"].y += (140.0 if ball["pos"].y < 95.0 else -140.0)
			elif ball["pos"].x > 1235.0:
				ball["pos"].x = 1235.0
				ball["vel"].x = -abs(ball["vel"].x) * 0.85
				if ball["pos"].y < 95.0 or ball["pos"].y > 625.0:
					ball["vel"].y += (140.0 if ball["pos"].y < 95.0 else -140.0)
		if round_timer <= 0: declare_high_score_winner()

	elif state == "FLAG":
		round_timer -= delta
		if flag_carrier == -1:
			for pid in players.keys():
				if players[pid]["alive"] and players[pid].get("flag_cd", 0.0) <= 0.0 and players[pid]["pos"].distance_to(flag_pos) < 36.0:
					flag_carrier = pid
					players[pid]["flag_cd"] = 1.0
					trigger_fx(flag_pos, Color.GOLD, 16, 6.0, "BAYRAK ALINDI!", "COIN", 70.0)
					break
		elif players.has(flag_carrier) and players[flag_carrier]["alive"]:
			flag_pos = players[flag_carrier]["pos"]
			players[flag_carrier]["score"] += delta * 10.0
		else:
			flag_carrier = -1
		if round_timer <= 0: declare_high_score_winner()

	elif state == "MINES":
		mine_spawn_timer -= delta
		if mine_spawn_timer <= 0 and mines.size() < 14:
			mine_spawn_timer = 1.6
			spawn_mine()
		for i in range(mines.size() - 1, -1, -1):
			var mn = mines[i]
			if mn["arm"] > 0:
				mn["arm"] -= delta
			else:
				for pid in players.keys():
					var p = players[pid]
					if p["alive"] and p["pos"].distance_to(mn["pos"]) < 28.0:
						if p["shield"] <= 0:
							p["alive"] = false
							trigger_fx(mn["pos"], Color.RED, 45, 22.0, "MAYIN PATLADI!", "BOOM", 140.0)
						else:
							trigger_fx(mn["pos"], Color.DODGER_BLUE, 20, 8.0, "KALKAN KORUDU!", "HIT", 80.0)
						mines.remove_at(i)
						break
		check_last_standing_only()

	elif state == "SUMO":
		for pid in players.keys():
			var p = players[pid]
			if p["alive"]:
				if p["pos"].x < 34.0 or p["pos"].x > 1246.0 or p["pos"].y < 34.0 or p["pos"].y > 686.0:
					p["alive"] = false
					trigger_fx(p["pos"], Color.RED, 38, 18.0, "ARENADAN DÜŞTÜ!", "BOOM", 110.0)
		check_last_standing_only()

func check_last_standing_only():
	var alive_list = []
	for pid in players.keys():
		if players[pid]["alive"]: alive_list.append(pid)
	if alive_list.size() <= 1 and players.size() > 1:
		var w_id = alive_list[0] if alive_list.size() == 1 else -1
		var w_name = players[w_id]["name"] if w_id != -1 else "Kimse"
		end_round("SON HAYATTA KALAN: " + w_name + "!", w_id == my_id)

func check_last_standing_or_next_bomb():
	var alive_list = []
	for pid in players.keys():
		if players[pid]["alive"]: alive_list.append(pid)
	if alive_list.size() <= 1 and players.size() > 1:
		var w_id = alive_list[0] if alive_list.size() == 1 else -1
		var w_name = players[w_id]["name"] if w_id != -1 else "Kimse"
		end_round("KAZANAN: " + w_name + "!", w_id == my_id)
	elif alive_list.size() > 0:
		var next_id = alive_list[randi() % alive_list.size()]
		players[next_id]["bomb"] = true
		players[next_id]["pass_cd"] = 1.0
		bomb_timer = 12.0 if state == "POTATO" else 14.0
		last_beep_sec = 99

func declare_high_score_winner():
	var best_name = ""
	var best_id = -1
	var best_sc = -1
	for pid in players.keys():
		if int(players[pid]["score"]) > best_sc:
			best_sc = int(players[pid]["score"])
			best_name = players[pid]["name"]
			best_id = pid
	var unit = " KG" if state == "GLUTTON" else (" Tavuk" if state == "TURBO" else " Puan")
	end_round("ŞAMPİYON: " + best_name + " (" + str(best_sc) + unit + ")!", best_id == my_id)

func end_round(msg: String, won_by_me: bool = false):
	var reward = 75 if won_by_me else 50
	winner_lbl.text = msg + "\n(+" + str(reward) + " ALTIN KAZANDIN!)"
	round_timer = 5.2 if state == "TURBO" else 4.5
	if state == "TURBO":
		trigger_fx(Vector2(640, 360), Color.GOLD, 35, 10.0, "TAVUKLARI PİŞİRMİŞEM!", "CHICKEN_WIN", 140.0)
	if session_type == "NET" and is_host:
		rpc("client_reward_coins", reward)
	grant_coins_local(reward)

@rpc("authority", "reliable")
func client_reward_coins(amount: int):
	grant_coins_local(amount)

func grant_coins_local(amount: int):
	my_coins += amount
	save_progress()

@rpc("authority", "reliable")
func client_back_lobby():
	back_lobby_local()

func back_lobby_local():
	state = "LOBBY"
	hud_box.visible = false
	lobby_box.visible = true

@rpc("authority", "unreliable")
func sync_game(st, map_v, p_d, c_d, b_d, pw_d, cr_d, br_d, tn_d, nt_d, en_d, lz_d, mn_d, sb_d, fd_d, mon_d, mon_b, bl_d, fl_p, fl_c, kz, kc, rt, bt, wv, w_txt):
	if state != st or active_map_idx != map_v:
		active_map_idx = map_v
		build_map_layout(st, map_v)
	state = st
	players = p_d
	crystals = c_d
	bullets = b_d
	powerups = pw_d
	crates = cr_d
	barrels = br_d
	tnts = tn_d
	nitros = nt_d
	enemies = en_d
	lasers = lz_d
	mines = mn_d
	snowballs = sb_d
	foods = fd_d
	monster = mon_d
	monster_banner_timer = mon_b
	ball = bl_d
	flag_pos = fl_p
	flag_carrier = fl_c
	king_zone = kz
	king_contested = kc
	round_timer = rt
	bomb_timer = bt
	wave_num = wv
	winner_lbl.text = w_txt
	update_hud()
	queue_redraw()

func update_hud():
	if state == "MENU" or state == "LOBBY" or state == "SHOP":
		return
	var title_str = state
	for m in all_modes:
		if m["id"] == state:
			title_str = m["name"]
			break
	var map_tag = " [HARİTA " + ("A]" if active_map_idx == 0 else "B]")
	var timer_txt = ""
	if state == "BOMB":
		timer_txt = "BOMBA: " + str(ceil(bomb_timer)) + "sn"
	elif state == "POTATO":
		timer_txt = "PATATES: " + str(ceil(bomb_timer)) + "sn"
	elif state in ["SNOWBALL", "MONSTER", "ONESHOT", "LASER", "MINES", "SUMO"]:
		timer_txt = "HAYATTA KAL"
	else:
		timer_txt = "SÜRE: " + str(ceil(round_timer)) + "sn"

	top_hud_lbl.text = title_str + map_tag + "   |   " + timer_txt
	var sc_txt = ""
	var shown = 0
	for pid in players.keys():
		shown += 1
		if shown > 8:
			sc_txt += " (+%d kişi)" % (players.size() - 8)
			break
		var p = players[pid]
		var badge = ""
		if p["bomb"]:
			badge = " [PATATES!]" if state == "POTATO" else " [BOMBA!]"
		elif state == "ESCAPE" and p["is_hunter"]:
			badge = " [CANAVAR!]"
		elif state == "FLAG" and flag_carrier == pid:
			badge = " [BAYRAK]"
		elif not p["alive"]:
			badge = " [ELENDİ]"
		elif p["stun"] > 0:
			badge = " [SERSEM]"
		elif state == "GLUTTON":
			badge = ": " + str(int(p["score"])) + "kg"
		else:
			badge = ": " + str(int(p["score"]))
		sc_txt += p["name"] + badge + "   "
	sub_hud_lbl.text = sc_txt

func draw_character_sprite(pl: Dictionary, pid: int, brightness_mul: float = 1.0):
	var p = pl["pos"]
	var d = pl["last_dir"]
	var col = pl["color"] * brightness_mul
	col.a = pl["color"].a
	var ang = d.angle()

	var char_scale: float = 1.0
	if state == "ESCAPE" and pl.get("is_hunter", false):
		char_scale = 1.65
		col = Color.MAGENTA * brightness_mul
		col.a = 1.0
	elif state == "GLUTTON":
		char_scale = pl.get("fat_scale", 1.0)

	if state == "SNOWBALL" and pl["snow_size"] > 2.0:
		var sb_pos = p + d * (22.0 + pl["snow_size"] * 0.6)
		draw_circle(sb_pos + Vector2(3, 5), pl["snow_size"], Color(0.5, 0.7, 0.9, 0.45))
		draw_circle(sb_pos, pl["snow_size"], Color.WHITE)
		draw_arc(sb_pos, pl["snow_size"], 0, TAU, 24, Color.LIGHT_SKY_BLUE, 2.5)

	draw_circle(p + Vector2(4, 6), 20.0 * char_scale, Color(0, 0, 0, 0.45))

	if muzzle_flashes.get(pid, 0.0) > 0:
		draw_circle(p + d * 32.0, 11.0, Color.YELLOW)

	var draw_ang = (ang + PI * 0.5) if pl["stun"] > 0 else ang
	var draw_col = (Color(0.6, 0.85, 1.0) * brightness_mul) if pl["stun"] > 0 else col
	draw_col.a = 1.0

	var tex: Texture2D = tex_skins[pl["skin"] % tex_skins.size()] if not tex_skins.is_empty() else null
	if tex != null:
		draw_set_transform(p, draw_ang, Vector2(char_scale, char_scale))
		draw_texture_rect(tex, Rect2(-26, -24, 52, 48), false, draw_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_circle(p, 20.0 * char_scale, draw_col)
		draw_line(p, p + d * 28.0 * char_scale, Color.WHITE * brightness_mul, 4.0)

	if state == "ESCAPE" and pl.get("is_hunter", false):
		draw_arc(p, 38.0, 0, TAU, 28, Color.RED, 3.5)

	if pl["stun"] > 0:
		draw_arc(p + Vector2(0, -24), 14.0, global_time * 8.0, global_time * 8.0 + PI, 16, Color.YELLOW, 3.0)
		draw_string(ThemeDB.fallback_font, p + Vector2(-22, -36), str(snapped(pl["stun"], 0.1)) + "s", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)
	else:
		var name_col = (Color.BLACK if state == "SNOWBALL" else Color.WHITE) * brightness_mul
		name_col.a = 1.0
		draw_string(ThemeDB.fallback_font, p + Vector2(-28, -28 * char_scale - 6), pl["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, name_col)

	if pl["shield"] > 0:
		draw_arc(p, 30.0 * char_scale, 0, TAU, 32, Color.DODGER_BLUE, 3.5)
	if pl["bomb"]:
		var pulse = 9.0 + sin(global_time * 20.0) * 3.0
		var bomb_col = Color.ORANGE if state == "POTATO" else Color.RED
		draw_circle(p + Vector2(0, -48), pulse, bomb_col)
	if state in CRYSTAL_MODES + ["INVASION", "MONSTER"]:
		draw_rect(Rect2(p + Vector2(-20, -44), Vector2(40, 5)), Color(0.2, 0.2, 0.2), true)
		draw_rect(Rect2(p + Vector2(-20, -44), Vector2(40 * (pl["hp"] / float(pl["max_hp"])), 5)), Color.LIME_GREEN * brightness_mul, true)

func draw_tiled_bg(tint: Color):
	if tex_floor != null:
		for x in range(0, 1280, 64):
			for y in range(0, 720, 64):
				draw_texture_rect(tex_floor, Rect2(x, y, 64, 64), false, tint)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.07, 0.11), true)

func draw_podium(center: Vector2, scale_mul: float, s_idx: int, c_idx: int):
	draw_circle(center, 66.0, Color(0.04, 0.08, 0.14, 0.9))
	draw_arc(center, 66.0, global_time * 1.5, global_time * 1.5 + PI * 1.4, 32, Color.CYAN, 3.5)
	draw_arc(center, 52.0, -global_time * 2.0, -global_time * 2.0 + PI * 1.2, 32, Color.GOLD, 2.5)
	var p_col = palette[c_idx % palette.size()]
	var p_tex: Texture2D = tex_skins[s_idx % tex_skins.size()] if not tex_skins.is_empty() else null
	if p_tex != null:
		draw_set_transform(center, global_time * 0.9, Vector2(scale_mul, scale_mul))
		draw_texture_rect(p_tex, Rect2(-26, -24, 52, 48), false, p_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_joysticks():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for js in joysticks:
		var c: Vector2 = js["center"]
		var k: Vector2 = js["knob"]
		var r: float = js["radius"]
		var col: Color = js["color"]
		var active = (js["touch_idx"] != -2)

		draw_circle(c, r, Color(0.04, 0.08, 0.14, 0.55 if active else 0.38))
		draw_arc(c, r, 0, TAU, 36, Color(col.r, col.g, col.b, 0.85 if active else 0.45), 3.0)
		if active:
			draw_line(c, k, Color(col.r, col.g, col.b, 0.5), 4.0)
		draw_circle(k, r * 0.42, Color(col.r, col.g, col.b, 0.85 if active else 0.55))
		draw_arc(k, r * 0.42, 0, TAU, 24, Color.WHITE, 2.0)

func draw_minimap():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mm_size := Vector2(168, 96)
	var mm_pos := Vector2(1280.0 - mm_size.x - 16.0, 56.0)
	var box := Rect2(mm_pos, mm_size)

	draw_rect(box, Color(0.03, 0.06, 0.12, 0.78), true)
	draw_rect(box, Color(0.0, 0.9, 1.0, 0.8), false, 2.0)

	var to_mm := func(world_pt: Vector2) -> Vector2:
		var nx := clampf((world_pt.x - 20.0) / 1240.0, 0.0, 1.0)
		var ny := clampf((world_pt.y - 20.0) / 680.0, 0.0, 1.0)
		return Vector2(box.position.x + nx * box.size.x, box.position.y + ny * box.size.y)

	for w in walls:
		var w_top_left: Vector2 = to_mm.call(w.position)
		var w_end: Vector2 = to_mm.call(w.end)
		draw_rect(Rect2(w_top_left, (w_end - w_top_left).max(Vector2(2, 2))), Color(0.55, 0.7, 0.85, 0.65), true)

	if state == "SOCCER":
		var b_pt: Vector2 = to_mm.call(ball["pos"])
		draw_circle(b_pt, 3.5, Color.GOLD)

	if state == "FLAG":
		var f_pt: Vector2 = to_mm.call(flag_pos)
		draw_circle(f_pt, 3.5, Color.GOLD)

	for pid in players.keys():
		var pl = players[pid]
		if pl["alive"]:
			var dot_col = Color.LIME_GREEN if pid == my_id else (Color.MAGENTA if pl.get("is_hunter", false) else Color.ORANGE_RED)
			var dot_r = 4.2 if pid == my_id else 3.0
			var p_pt: Vector2 = to_mm.call(pl["pos"])
			draw_circle(p_pt, dot_r, dot_col)

func _draw():
	if state == "MENU":
		draw_tiled_bg(Color(0.35, 0.42, 0.5))
		for i in range(12):
			var px = fmod(i * 115.0 + global_time * 25.0, 1280.0)
			var py = fmod(i * 67.0 + sin(global_time + i) * 30.0 + 720.0, 720.0)
			draw_circle(Vector2(px, py), 4.0, Color(0.0, 0.85, 0.9, 0.25))
		draw_podium(Vector2(210, 295), 1.45, my_skin_idx, my_color_idx)
		return

	if state == "SHOP":
		draw_tiled_bg(Color(0.28, 0.34, 0.42))
		draw_podium(Vector2(200, 340), 1.55, local_skins[shop_edit_slot - 1], local_colors[shop_edit_slot - 1])
		return

	if state == "LOBBY":
		draw_tiled_bg(Color(0.32, 0.38, 0.46))
		draw_podium(Vector2(507, 222), 1.4, local_skins[lobby_edit_slot - 1], local_colors[lobby_edit_slot - 1])
		return

	var cam_offset = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))

	if state == "SNOWBALL":
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.08, 0.14, 0.22), true)
		draw_set_transform(cam_offset, 0.0, Vector2.ONE)
		draw_rect(Rect2(24, 24, 1232, 672), Color(0.92, 0.96, 1.0), true)
		draw_rect(Rect2(24, 24, 1232, 672), Color(0.45, 0.78, 0.98), false, 5.0)
	elif tex_floor != null:
		var floor_tint = Color(0.75, 0.8, 0.85)
		if state == "SOCCER": floor_tint = Color(0.35, 0.78, 0.45)
		elif state == "ICE": floor_tint = Color(0.55, 0.88, 1.0)
		elif state in ["MONSTER", "ESCAPE"]: floor_tint = Color(0.62, 0.56, 0.68)
		elif state == "GLUTTON": floor_tint = Color(0.88, 0.78, 0.58)
		elif state == "TURBO": floor_tint = Color(0.92, 0.82, 0.62)
		elif active_map_idx == 1: floor_tint = Color(0.85, 0.75, 0.65)
		for x in range(0, 1280, 64):
			for y in range(0, 720, 64):
				draw_texture_rect(tex_floor, Rect2(x + cam_offset.x, y + cam_offset.y, 64, 64), false, floor_tint)
		draw_set_transform(cam_offset, 0.0, Vector2.ONE)
		var border_col = Color(1.0, 0.25, 0.15, 0.85) if state == "SUMO" else Color(0.0, 0.85, 0.75, 0.55)
		draw_rect(Rect2(34 if state == "SUMO" else 20, 34 if state == "SUMO" else 20, 1212 if state == "SUMO" else 1240, 652 if state == "SUMO" else 680), border_col, false, 5.0 if state == "SUMO" else 4.0)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.08, 0.12), true)
		draw_set_transform(cam_offset, 0.0, Vector2.ONE)

	if state == "SOCCER":
		draw_line(Vector2(640, 20), Vector2(640, 700), Color(1, 1, 1, 0.45), 3.0)
		draw_arc(Vector2(640, 360), 90.0, 0, TAU, 36, Color(1, 1, 1, 0.45), 3.0)
		draw_rect(Rect2(16, 250, 32, 220), Color(0.0, 0.8, 1.0, 0.45), true)
		draw_rect(Rect2(16, 250, 32, 220), Color.CYAN, false, 4.0)
		draw_rect(Rect2(1232, 250, 32, 220), Color(1.0, 0.45, 0.1, 0.45), true)
		draw_rect(Rect2(1232, 250, 32, 220), Color.ORANGE_RED, false, 4.0)
		draw_circle(ball["pos"] + Vector2(4, 6), 20.0, Color(0, 0, 0, 0.4))
		draw_circle(ball["pos"], 20.0, Color.WHITE)
		draw_arc(ball["pos"], 20.0, 0, TAU, 24, Color.BLACK, 3.0)
		draw_circle(ball["pos"], 7.0, Color.DARK_SLATE_GRAY)

	for fp in footprints:
		var fp_col = Color(0.7, 0.82, 0.95, fp["life"] * 0.7) if state == "SNOWBALL" else Color(0.1, 0.15, 0.2, fp["life"] * 0.5)
		draw_circle(fp["pos"], 4.0, fp_col)

	for bp in boost_pads:
		var p_pos: Vector2 = bp["pos"]
		var p_dir: Vector2 = bp["dir"].normalized()
		var perp: Vector2 = p_dir.orthogonal()
		draw_circle(p_pos, 26.0, Color(0.0, 0.9, 1.0, 0.32))
		draw_arc(p_pos, 26.0, 0, TAU, 24, Color.CYAN, 2.5)
		var tip = p_pos + p_dir * 16.0
		var tail = p_pos - p_dir * 12.0
		draw_line(tail, tip, Color.WHITE, 4.0)
		var arrow_head = PackedVector2Array([tip, tip - p_dir * 9.0 + perp * 7.0, tip - p_dir * 9.0 - perp * 7.0])
		draw_colored_polygon(arrow_head, Color.YELLOW)

	if state == "KING":
		var z_col = Color(1.0, 0.2, 0.2, 0.32) if king_contested else Color(1.0, 0.85, 0.0, 0.26)
		var ring_col = Color.RED if king_contested else Color.GOLD
		draw_circle(king_zone, 100.0, z_col)
		draw_arc(king_zone, 100.0, 0, TAU, 48, ring_col, 4.5)

	if state == "MINES":
		for mn in mines:
			var alpha = 0.85 if mn["arm"] > 0 else 0.36
			draw_circle(mn["pos"], 16.0, Color(1.0, 0.15, 0.15, alpha))
			draw_arc(mn["pos"], 16.0, 0, TAU, 20, Color(1.0, 0.85, 0.0, alpha), 2.5)

	if state == "GLUTTON":
		for fd in foods:
			var fp = fd["pos"]
			var bob = sin(global_time * 5.0 + fp.x) * 3.0
			draw_circle(fp + Vector2(0, bob), 14.0, fd["col"])
			draw_arc(fp + Vector2(0, bob), 14.0, 0, TAU, 20, Color.WHITE, 2.0)

	for w in walls:
		draw_rect(Rect2(w.position + Vector2(6, 6), w.size), Color(0, 0, 0, 0.45), true)
		if tex_wall != null:
			var tx = int(w.position.x)
			while tx < int(w.end.x):
				var ty = int(w.position.y)
				while ty < int(w.end.y):
					draw_texture_rect(tex_wall, Rect2(tx, ty, 48, 48), false)
					ty += 48
				tx += 48
		else:
			draw_rect(w, Color(0.16, 0.26, 0.36), true)
		draw_rect(w, Color(0.4, 0.75, 0.9, 0.7), false, 2.0)

	for cr in crates:
		var cp = cr["pos"]
		if tex_crate != null:
			draw_texture_rect(tex_crate, Rect2(cp - Vector2(20, 20), Vector2(40, 40)), false)
		else:
			draw_rect(Rect2(cp - Vector2(18, 18), Vector2(36, 36)), Color(0.55, 0.35, 0.16), true)
			draw_rect(Rect2(cp - Vector2(18, 18), Vector2(36, 36)), Color(0.8, 0.55, 0.25), false, 2.5)

	if state == "MONSTER":
		for tn in tnts:
			var tp = tn["pos"]
			draw_rect(Rect2(tp - Vector2(20, 20), Vector2(40, 40)), Color(0.88, 0.14, 0.14), true)
			draw_rect(Rect2(tp - Vector2(20, 20), Vector2(40, 40)), Color.YELLOW, false, 2.5)
			draw_string(ThemeDB.fallback_font, tp + Vector2(-14, 5), "TNT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
			if tn["timer"] > 0.0:
				draw_string(ThemeDB.fallback_font, tp + Vector2(-12, -26), str(snapped(tn["timer"], 0.1)) + "s", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.YELLOW)

		for nt in nitros:
			var np = nt["pos"]
			draw_rect(Rect2(np - Vector2(20, 20), Vector2(40, 40)), Color(0.0, 0.72, 0.92), true)
			draw_rect(Rect2(np - Vector2(20, 20), Vector2(40, 40)), Color.WHITE, false, 2.5)
			draw_string(ThemeDB.fallback_font, np + Vector2(-18, 5), "NİTRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

		for br in barrels:
			var bp = br["pos"]
			draw_rect(Rect2(bp - Vector2(20, 20), Vector2(40, 40)), Color(0.45, 0.28, 0.14), true)
			draw_rect(Rect2(bp - Vector2(20, 20), Vector2(40, 40)), Color(0.85, 0.6, 0.3), false, 2.5)
			draw_line(bp - Vector2(18, 0), bp + Vector2(18, 0), Color(0.25, 0.15, 0.05), 3.0)

		var mp = monster["pos"]
		draw_circle(mp + Vector2(5, 8), 38.0, Color(0, 0, 0, 0.45))
		var m_col = Color(0.45, 0.2, 0.65) if monster["state"] == "SLEEP" else Color(1.0, 0.15, 0.35)
		draw_circle(mp, 38.0, m_col)
		draw_arc(mp, 38.0, 0, TAU, 32, Color.GOLD, 3.5)
		if monster["state"] == "SLEEP":
			draw_line(mp + Vector2(-16, -6), mp + Vector2(-4, -6), Color.WHITE, 3.0)
			draw_line(mp + Vector2(4, -6), mp + Vector2(16, -6), Color.WHITE, 3.0)
			var z_off = sin(global_time * 3.0) * 6.0
			draw_string(ThemeDB.fallback_font, mp + Vector2(22, -34 + z_off), "Zzz...", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.CYAN)
		else:
			for sp_i in range(6):
				var sp_ang = monster["spin"] + sp_i * TAU / 6.0
				draw_line(mp + Vector2.RIGHT.rotated(sp_ang) * 34.0, mp + Vector2.RIGHT.rotated(sp_ang) * 52.0, Color.ORANGE_RED, 5.0)
			draw_circle(mp + Vector2(-11, -8), 5.5, Color.YELLOW)
			draw_circle(mp + Vector2(11, -8), 5.5, Color.YELLOW)
	else:
		for br in barrels:
			var bp = br["pos"]
			if tex_barrel != null:
				draw_texture_rect(tex_barrel, Rect2(bp - Vector2(20, 20), Vector2(40, 40)), false, Color(1.0, 0.4, 0.4))
			else:
				draw_circle(bp, 18.0, Color(0.85, 0.15, 0.15))
			draw_string(ThemeDB.fallback_font, bp + Vector2(-14, 5), "TNT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

	for lz in lasers:
		var end_pt = lz["pos"] + lz["dir"] * 1300.0
		if lz["warn"] > 0:
			draw_line(lz["pos"], end_pt, Color(1.0, 0.2, 0.2, 0.45), 4.0)
		else:
			draw_line(lz["pos"], end_pt, Color(1.0, 0.1, 0.1, 0.9), 26.0)
			draw_line(lz["pos"], end_pt, Color.WHITE, 8.0)

	if state in CRYSTAL_MODES:
		for c in crystals:
			var bob = sin(global_time * 5.0 + c.x) * 3.0
			var cp = c + Vector2(0, bob)
			if state == "TURBO":
				draw_line(cp + Vector2(-10, 8), cp + Vector2(2, -2), Color.ANTIQUE_WHITE, 5.0)
				draw_circle(cp + Vector2(-11, 9), 4.0, Color.ANTIQUE_WHITE)
				draw_circle(cp + Vector2(5, -5), 11.0, Color(0.82, 0.42, 0.12))
				draw_arc(cp + Vector2(5, -5), 11.0, 0, TAU, 20, Color.GOLD, 2.0)
			else:
				var pts = PackedVector2Array([cp + Vector2(0, -15), cp + Vector2(13, 0), cp + Vector2(0, 15), cp + Vector2(-13, 0)])
				draw_colored_polygon(pts, Color(0.2, 0.95, 1.0))
				draw_polyline(pts, Color.WHITE, 1.5)

	for pw in powerups:
		var col_map = {"TRIPLE": Color.ORANGE, "SHIELD": Color.DODGER_BLUE, "SPEED": Color.LIME, "LASER_GUN": Color.MAGENTA, "HEAL": Color.SPRING_GREEN}
		var c = col_map[pw["type"]]
		draw_rect(Rect2(pw["pos"] - Vector2(15, 15), Vector2(30, 30)), c, true)
		draw_rect(Rect2(pw["pos"] - Vector2(15, 15), Vector2(30, 30)), Color.WHITE, false, 2.0)

	for en in enemies:
		var ep = en["pos"]
		var sz = 58.0 if en["boss"] else 44.0
		var e_tex = tex_robot_enemy if en["boss"] else tex_zombie
		draw_circle(ep + Vector2(3, 5), sz * 0.4, Color(0, 0, 0, 0.4))
		if e_tex != null:
			draw_texture_rect(e_tex, Rect2(ep - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false, (Color(1.0, 0.6, 0.6) if en["boss"] else Color.WHITE))
		else:
			draw_circle(ep, sz * 0.4, Color.CRIMSON)

	for pid in players.keys():
		var pl = players[pid]
		if pl["alive"]:
			draw_character_sprite(pl, pid, 1.0)

	if state == "FLAG":
		var f_draw = flag_pos + (Vector2(0, -38) if flag_carrier != -1 else Vector2.ZERO)
		draw_line(f_draw, f_draw + Vector2(0, -28), Color.WHITE, 3.5)
		var tri = PackedVector2Array([f_draw + Vector2(0, -28), f_draw + Vector2(22, -20), f_draw + Vector2(0, -12)])
		draw_colored_polygon(tri, Color.GOLD)

	draw_set_transform(cam_offset, 0.0, Vector2.ONE)

	for sb in snowballs:
		draw_circle(sb["pos"], sb["radius"], Color.WHITE)
		draw_arc(sb["pos"], sb["radius"], 0, TAU, 24, Color.LIGHT_SKY_BLUE, 2.5)

	for b in bullets:
		var b_col = Color.MAGENTA if b["laser"] else Color.YELLOW
		draw_circle(b["pos"], (9.0 if b["laser"] else 6.5), b_col)

	for sw in shockwaves:
		draw_arc(sw["pos"], sw["radius"], 0, TAU, 36, sw["color"], 3.5)

	for pt in particles:
		draw_circle(pt["pos"], pt["size"], pt["color"])

	if state == "DARK" and players.has(my_id):
		var my_p = players[my_id]["pos"]
		draw_arc(my_p, 355.0, 0, TAU, 64, Color(0.01, 0.02, 0.04, 0.96), 400.0)
		draw_arc(my_p, 155.0, 0, TAU, 48, Color(0.3, 0.85, 1.0, 0.25), 3.0)
		for pid in players.keys():
			var pl = players[pid]
			if pl["alive"]:
				var br = 1.0 if (pid == my_id or pl["pos"].distance_to(my_p) < 155.0) else 0.65
				draw_character_sprite(pl, pid, br)

	if state == "MONSTER" and monster_banner_timer > 0.0:
		draw_rect(Rect2(340, 88, 600, 62), Color(0.65, 0.05, 0.15, 0.88), true)
		draw_rect(Rect2(340, 88, 600, 62), Color.GOLD, false, 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(495, 130), "O C UYANDI!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.YELLOW)

	for ft in floating_texts:
		draw_string(ThemeDB.fallback_font, ft["pos"], ft["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ft["color"])

	draw_minimap()
	draw_joysticks()

# ==============================================================================
# GEMARENA 2.0 — TAM ÇİFT YÖNLÜ WEB / APK / EXE ONLINE SENKRONİZASYON MODÜLÜ
# ==============================================================================
func on_web_error(err_msg: String) -> void:
	status_lbl.text = err_msg

func on_web_client_joined_ok(room_code: String, assigned_id: int) -> void:
	session_type = "WEB_ONLINE"
	is_host = false
	my_id = assigned_id
	players.clear()
	register_player(assigned_id, my_name, false, local_skins[0], local_colors[0])
	open_lobby()
	host_ip_lbl.text = "ONLINE ODA: " + room_code

func open_web_online_lobby(room_code: String) -> void:
	session_type = "WEB_ONLINE"
	is_host = true
	my_id = 1
	my_name = name_input.text.strip_edges() if name_input.text.strip_edges() != "" else my_name
	if state != "LOBBY":
		players.clear()
		register_player(1, my_name + " (Kurucu)", false, local_skins[0], local_colors[0])
		open_lobby()
	host_ip_lbl.text = "ONLINE ODA KODU: " + room_code
	update_web_online_players(WebOnlineBridge.online_players)

func apply_web_player_custom(pid: int, s_idx: int, c_idx: int) -> void:
	apply_customization(pid, c_idx, s_idx, 0, 0)

func update_web_online_players(players_dict: Dictionary) -> void:
	if not is_host:
		return
	for pid in players_dict.keys():
		var pinfo = players_dict[pid]
		if not players.has(pid):
			register_player(pid, str(pinfo["name"]), false, int(pinfo.get("skin", 0)), int(pinfo.get("color", 0)))
			if state != "MENU" and state != "LOBBY" and state != "SHOP":
				players[pid]["pos"] = find_free_spot(22.0)
				players[pid]["hp"] = 1 if state == "ONESHOT" else players[pid]["max_hp"]
				players[pid]["alive"] = true
	for existing_id in players.keys():
		if existing_id != 1 and not players_dict.has(existing_id):
			players.erase(existing_id)
			_web_prev_fire.erase(existing_id)
	if state == "LOBBY":
		update_lobby_ui()

func _send_web_client_move_if_needed(dir: Vector2) -> void:
	if dir.distance_to(_web_last_sent_dir) > 0.08 or (dir == Vector2.ZERO and _web_last_sent_dir != Vector2.ZERO):
		_web_last_sent_dir = dir
		WebOnlineBridge.send_client_input({"kind": "MOVE", "dx": dir.x, "dy": dir.y})

func _update_web_online_actors(delta: float) -> void:
	if not is_host or state in ["MENU", "LOBBY", "SHOP"]:
		return
	for pid in WebOnlineBridge.online_players.keys():
		if not players.has(pid):
			continue
		var inp = WebOnlineBridge.online_players[pid]
		var dir: Vector2 = inp.get("dir", Vector2.ZERO)
		if dir.length() > 0.05:
			move_player(pid, dir.limit_length(1.0), delta)
		var is_firing: bool = inp.get("fire", false)
		var was_firing: bool = _web_prev_fire.get(pid, false)
		if is_firing and not was_firing:
			server_action(pid)
		_web_prev_fire[pid] = is_firing
		if inp.get("dash", false):
			inp["dash"] = false
			server_dash(pid)

func _broadcast_web_game_state(delta: float) -> void:
	_web_sync_cd -= delta
	if _web_sync_cd > 0.0:
		return
	_web_sync_cd = 0.05
	var pack: Dictionary = {
		"st": state, "map_v": active_map_idx,
		"p_d": players, "c_d": crystals, "b_d": bullets, "pw_d": powerups,
		"cr_d": crates, "br_d": barrels, "tn_d": tnts, "nt_d": nitros,
		"en_d": enemies, "lz_d": lasers, "mn_d": mines, "sb_d": snowballs,
		"fd_d": foods, "mon_d": monster, "mon_b": monster_banner_timer,
		"bl_d": ball, "fl_p": flag_pos, "fl_c": flag_carrier,
		"kz": king_zone, "kc": king_contested, "rt": round_timer,
		"bt": bomb_timer, "wv": wave_num, "w_txt": winner_lbl.text
	}
	WebOnlineBridge.send_host_sync({"kind": "GAME_STATE", "blob": var_to_str(pack)})

func on_web_state_update(payload: Dictionary) -> void:
	if is_host:
		return
	var kind: String = str(payload.get("kind", ""))
	if kind == "LOBBY":
		var parsed_players: Variant = str_to_var(str(payload.get("players", "{}")))
		if typeof(parsed_players) == TYPE_DICTIONARY:
			players = parsed_players
		selected_mode = str(payload.get("mode", "ARENA"))
		max_lobby_players = int(payload.get("cap", 24))
		bot_difficulty = int(payload.get("bot_diff", BotDifficulty.NORMAL))
		host_ip_lbl.text = "ONLINE ODA: " + str(payload.get("code", ""))
		update_lobby_ui()
	elif kind == "START_MATCH":
		start_match_local(str(payload.get("mode", "ARENA")), int(payload.get("map", 0)))
	elif kind == "BACK_LOBBY":
		back_lobby_local()
	elif kind == "GAME_STATE":
		var decoded_state: Variant = str_to_var(str(payload.get("blob", "{}")))
		if typeof(decoded_state) == TYPE_DICTIONARY:
			var d: Dictionary = decoded_state
			if not d.is_empty():
				sync_game(
					d["st"], d["map_v"], d["p_d"], d["c_d"], d["b_d"], d["pw_d"],
					d["cr_d"], d["br_d"], d["tn_d"], d["nt_d"], d["en_d"], d["lz_d"],
					d["mn_d"], d["sb_d"], d["fd_d"], d["mon_d"], d["mon_b"], d["bl_d"],
					d["fl_p"], d["fl_c"], d["kz"], d["kc"], d["rt"], d["bt"], d["wv"], d["w_txt"]
				)
