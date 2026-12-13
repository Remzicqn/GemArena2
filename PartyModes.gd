extends Node

# --- CANAVARDAN KAÇ MODU ---
func start_escape_the_monster(player_ids: Array) -> Dictionary:
	if player_ids.is_empty():
		return {}
	var monster_id = player_ids[randi() % player_ids.size()]
	var roles := {}
	for pid in player_ids:
		roles[pid] = {
			"is_monster": pid == monster_id,
			"speed_multiplier": 1.25 if pid == monster_id else 1.0,
			"scale": 1.6 if pid == monster_id else 1.0
		}
	return roles

# --- SICAK PATATES MODU ---
var potato_holder_id: String = ""
var potato_timer: float = 15.0

func start_hot_potato(player_ids: Array) -> void:
	if player_ids.is_empty():
		return
	potato_holder_id = player_ids[randi() % player_ids.size()]
	potato_timer = randf_range(12.0, 20.0)

func pass_potato(from_id: String, to_id: String) -> void:
	if from_id == potato_holder_id:
		potato_holder_id = to_id

# --- OBEZ DOYURMACA MODU ---
var glutton_weights: Dictionary = {} # { "player_id": 100.0 }

func feed_glutton(player_id: String, food_points: float) -> float:
	var current: float = glutton_weights.get(player_id, 100.0)
	current = maxf(50.0, current + food_points) # Acı biber eksi puan verebilir
	glutton_weights[player_id] = current
	return current
