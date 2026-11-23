extends Node

signal profile_updated()
signal lobby_updated()
signal match_question_received(question_data: Dictionary)
signal match_timer_updated(time_left: float, max_time: float, answered_count: int, total_players: int)
signal match_answer_locked(choice_index: int)
signal match_lifeline_received(lifeline_data: Dictionary)
signal match_reveal_received(reveal_data: Dictionary)
signal match_scoreboard_received(scoreboard_data: Dictionary)
signal match_ended_received(end_data: Dictionary)
signal player_reaction_received(user_id: String, anim_name: String)
signal server_error_received(message: String)
signal connection_status_changed(connected: bool, status_text: String)

var is_authenticated: bool = false
var is_training_mode: bool = false
var user_id: String = ""
var username: String = "Jogador"
var device_id: String = ""

var profile: Dictionary = {
	"user_id": "",
	"username": "Jogador",
	"level": 1,
	"xp": 0,
	"coins": 250,
	"wins": 0,
	"matches_played": 0,
	"total_score": 0,
	"correct_count": 0,
	"wrong_count": 0,
	"total_response_ms": 0,
	"equipped": {
		"character_id": "char_leo",
		"outfit_id": "outfit_default",
		"hair_id": "hair_default",
		"skin_id": "skin_default",
		"eye_id": "eye_default",
		"glasses_id": "none",
		"hat_id": "none",
		"victory_anim_id": "Celebrate",
		"effect_id": "fx_confetti_gold",
	},
	"unlocked_items": [
		"char_leo", "char_luna", "char_rafa", "char_mika",
		"outfit_default", "hair_default", "skin_default", "eye_default",
		"none", "Celebrate", "fx_confetti_gold"
	]
}

var current_match_id: String = ""
var current_room_code: String = ""
var current_mode: String = "classic"
var selected_category: String = "Todas"
var custom_question_count: int = 0 # 0 = padrão do modo, ou 5, 10, 15, 20
var custom_time_limit: int = 0     # 0 = padrão do modo, ou 10, 12, 15, 20, 30
var custom_max_players: int = 8    # 2, 4, 6 ou 8 jogadores
var current_is_private: bool = false
var host_user_id: String = ""
var lobby_players: Array = []
var last_daily_claim: String = ""
var tutorial_seen: bool = false

var current_question: Dictionary = {}
var last_reveal: Dictionary = {}
var last_scoreboard: Dictionary = {}
var last_match_end: Dictionary = {}
var match_history: Array = []
var global_ranking: Array = []
var friends_ranking: Array = []

const LOCAL_IDENTITY_PATH := "user://player_identity.cfg"

func _ready() -> void:
	_load_or_create_device_id()

func _load_or_create_device_id() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LOCAL_IDENTITY_PATH) == OK:
		device_id = String(cfg.get_value("identity", "device_id", ""))
		username = String(cfg.get_value("identity", "username", "Jogador"))
		last_daily_claim = String(cfg.get_value("progression", "last_daily_claim", ""))
		tutorial_seen = bool(cfg.get_value("progression", "tutorial_seen", false))
		profile["coins"] = int(cfg.get_value("progression", "coins", profile.get("coins", 250)))
		profile["xp"] = int(cfg.get_value("progression", "xp", 0))
		profile["level"] = int(cfg.get_value("progression", "level", 1))
		profile["wins"] = int(cfg.get_value("progression", "wins", 0))
		profile["matches_played"] = int(cfg.get_value("progression", "matches_played", 0))
		profile["total_score"] = int(cfg.get_value("progression", "total_score", 0))
		profile["correct_count"] = int(cfg.get_value("progression", "correct_count", 0))
		profile["wrong_count"] = int(cfg.get_value("progression", "wrong_count", 0))
		if cfg.has_section_key("progression", "equipped"):
			var saved_eq = cfg.get_value("progression", "equipped")
			if saved_eq is Dictionary and not saved_eq.is_empty():
				profile["equipped"] = saved_eq
		if cfg.has_section_key("progression", "unlocked_items"):
			var saved_unl = cfg.get_value("progression", "unlocked_items")
			if saved_unl is Array and not saved_unl.is_empty():
				profile["unlocked_items"] = saved_unl
	if device_id.is_empty():
		device_id = "sq_%s_%d" % [OS.get_name().to_lower(), randi_range(100000, 99999999)]
		save_identity()

func save_identity() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("identity", "device_id", device_id)
	cfg.set_value("identity", "username", username)
	cfg.set_value("progression", "last_daily_claim", last_daily_claim)
	cfg.set_value("progression", "tutorial_seen", tutorial_seen)
	cfg.set_value("progression", "coins", int(profile.get("coins", 250)))
	cfg.set_value("progression", "xp", int(profile.get("xp", 0)))
	cfg.set_value("progression", "level", int(profile.get("level", 1)))
	cfg.set_value("progression", "wins", int(profile.get("wins", 0)))
	cfg.set_value("progression", "matches_played", int(profile.get("matches_played", 0)))
	cfg.set_value("progression", "total_score", int(profile.get("total_score", 0)))
	cfg.set_value("progression", "correct_count", int(profile.get("correct_count", 0)))
	cfg.set_value("progression", "wrong_count", int(profile.get("wrong_count", 0)))
	cfg.set_value("progression", "equipped", profile.get("equipped", {}))
	cfg.set_value("progression", "unlocked_items", profile.get("unlocked_items", []))
	cfg.save(LOCAL_IDENTITY_PATH)

func can_claim_daily() -> bool:
	var today := Time.get_date_string_from_system()
	return last_daily_claim != today

func claim_daily_bonus() -> Dictionary:
	var today := Time.get_date_string_from_system()
	if last_daily_claim == today:
		return {"ok": false, "error": "Bônus de hoje já resgatado! Volte amanhã."}
	last_daily_claim = today
	profile["coins"] = int(profile.get("coins", 0)) + 100
	save_identity()
	emit_signal("profile_updated")
	return {"ok": true, "coins_added": 100, "coins_total": int(profile["coins"])}

func award_offline_rewards(xp_gain: int, coin_gain: int, won: bool, correct_inc: int, wrong_inc: int, score_inc: int) -> void:
	var cur_xp := int(profile.get("xp", 0)) + maxi(xp_gain, 0)
	profile["xp"] = cur_xp
	profile["level"] = maxi(1, 1 + (cur_xp / 250))
	profile["coins"] = int(profile.get("coins", 0)) + maxi(coin_gain, 0)
	profile["matches_played"] = int(profile.get("matches_played", 0)) + 1
	if won:
		profile["wins"] = int(profile.get("wins", 0)) + 1
	profile["correct_count"] = int(profile.get("correct_count", 0)) + maxi(correct_inc, 0)
	profile["wrong_count"] = int(profile.get("wrong_count", 0)) + maxi(wrong_inc, 0)
	profile["total_score"] = int(profile.get("total_score", 0)) + maxi(score_inc, 0)
	save_identity()
	emit_signal("profile_updated")

func buy_offline_item(category: String, item_id: String) -> Dictionary:
	var item := CatalogData.find_item(category, item_id)
	if item.is_empty():
		return {"ok": false, "error": "Item não encontrado."}
	var unlocked: Array = profile.get("unlocked_items", []).duplicate()
	if item_id in unlocked:
		return {"ok": true, "profile": profile}
	var price := int(item.get("price", 0))
	var coins := int(profile.get("coins", 0))
	if coins < price:
		return {"ok": false, "error": "Moedas insuficientes! Precisa de %d moedas." % price}
	profile["coins"] = coins - price
	unlocked.append(item_id)
	profile["unlocked_items"] = unlocked
	save_identity()
	emit_signal("profile_updated")
	return {"ok": true, "profile": profile}

func set_profile_data(new_profile: Dictionary) -> void:
	for k in new_profile.keys():
		profile[k] = new_profile[k]
	if profile.has("username") and not String(profile["username"]).is_empty():
		username = String(profile["username"])
	if profile.has("user_id") and not String(profile["user_id"]).is_empty():
		user_id = String(profile["user_id"])
	emit_signal("profile_updated")

func get_equipped() -> Dictionary:
	return profile.get("equipped", {})

const BASE_ANSWER_POINTS: int = 100

func combo_multiplier_for_streak(streak: int) -> int:
	if streak >= 10:
		return 10
	if streak >= 5:
		return 5
	if streak >= 2:
		return 2
	return 1

func is_all_in_round(q_idx: int, total_q: int, mode: String) -> bool:
	if mode == "survival":
		return ((q_idx + 1) % 5) == 0
	return total_q >= 3 and q_idx == total_q - 1

func compute_round_score(old_score: int, old_streak: int, is_correct: bool, is_skipped: bool, is_all_in: bool) -> Dictionary:
	if is_correct:
		var new_streak := old_streak + 1
		var mult := combo_multiplier_for_streak(new_streak)
		var normal_gain := BASE_ANSWER_POINTS * mult
		var new_score := old_score + normal_gain
		if is_all_in:
			new_score = (old_score * 2 + normal_gain) if old_score > 0 else (normal_gain * 2)
		return {
			"new_score": new_score,
			"points_gained": new_score - old_score,
			"new_streak": new_streak,
			"combo_mult": mult,
			"zeroed": false,
		}
	if is_skipped:
		return {
			"new_score": old_score,
			"points_gained": 0,
			"new_streak": 0,
			"combo_mult": 1,
			"zeroed": false,
		}
	if is_all_in:
		return {
			"new_score": 0,
			"points_gained": -old_score,
			"new_streak": 0,
			"combo_mult": 1,
			"zeroed": true,
		}
	return {
		"new_score": old_score,
		"points_gained": 0,
		"new_streak": 0,
		"combo_mult": 1,
		"zeroed": false,
	}

func is_host() -> bool:
	return is_training_mode or (not user_id.is_empty() and user_id == host_user_id)

func reset_match_runtime() -> void:
	current_match_id = ""
	current_room_code = ""
	host_user_id = ""
	lobby_players.clear()
	current_question.clear()
	last_reveal.clear()
	last_scoreboard.clear()
	last_match_end.clear()
